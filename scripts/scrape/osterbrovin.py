#!/usr/bin/env python3
"""Osterbrovin.dk scraper — Shopify.

Quirks (vidensbase, rekognosceret 2026-12):
- Kataloget ligger som ren JSON: /collections/rom/products.json?page=N&limit=250
  (verificeret endpoint, ~100 rom -> 1 side ved limit=250).
- Felter pr. produkt: title, handle (URL: /products/{handle}),
  variants[0].price (punktum-decimal, fx "229.00"), variants[0].available
  (bool — bruges direkte, in_stock må ALDRIG være NULL),
  image.src (cdn.shopify.com — domænet er allerede i remotePatterns),
  body_html med beskrivelse inkl. tabel (Land/Volumen/Alkohol).
- Volume_cl + abv parses fra tabellen i body_html via to_volume_cl/to_abv;
  fallback til to_float-parsing af title (nogle titles har "70 cl 40%").
- NB: Shopify-products.json kan indeholde produkter fra andre kategorier
  ved handle-kollisioner — valider at handle/sti stemmer ved tvivl.

Kør:  python3.11 scripts/scrape/osterbrovin.py   (NB: kræver Python 3.10+ —
      common.py bruger 'str | None'-syntaks; system-python3 på Mac er 3.8!)
Output: scripts/import/osterbrovin_import.sql
"""

import html as html_mod
import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, is_product_url, to_float, to_abv, to_ean, to_volume_cl, write_import_sql

BASE = "https://osterbrovin.dk"
# Kollektions-union (collections.json, verificeret 2026-12): hovedkollektionen
# 'rom' er kurateret og indeholder IKKE nødvendigvis brand-kollektionerne.
# 'cachaca' er med, fordi Juuls/whisky.dk/rombo/whiskyeksperten fører cachaça
# under deres rom-kategorier (aftale 2026-12-06: følg butiksskik).
# 'rom-gavekurv' er udeladt: gavekurve = flere flasker, ikke katalogprodukter.
COLLECTIONS = ("rom", "cachaca", "diplomatico-rom", "don-papa-rom", "fano-skibsrom")
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "osterbrovin_import.sql"
PAGE_LIMIT = 250


def strip_tags(fragment: str | None) -> str:
    """HTML -> tekst: unescape entities (whiskyeksperten-lærdom), fjern tags."""
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"</(p|div|tr|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def table_rows(body_html: str | None) -> dict[str, str]:
    """Parse spec-tabel i body_html til {'volumen': '70 cl', 'alkohol': '40%', ...}."""
    out: dict[str, str] = {}
    if not body_html:
        return out
    for m in re.finditer(r"<tr[^>]*>(.*?)</tr>", body_html, re.S | re.I):
        cells = re.findall(r"<t[hd][^>]*>(.*?)</t[hd]>", m.group(1), re.S | re.I)
        if len(cells) >= 2:
            key = strip_tags(cells[0]).lower().strip(": ")
            val = strip_tags(cells[1])
            if key and val:
                out[key] = val
    return out


def spec_volume_abv(title: str, body_html: str | None) -> tuple[float | None, float | None]:
    """Volumen/ABV fra titlen FØRST, derefter body_html-tabel.

    2026-12-07: Butikkens spec-tabel siger '70 cl' på tværs af variant-sider
    (35cl/5cl/450cl fik alle volumen 70!), så titlen — der bærer den reelle
    variant-størrelse — skal have forrang. Tabellen er kun fallback."""
    volume_cl = to_volume_cl(title)

    if volume_cl is None:
        spec = table_rows(body_html or "")
        for key, val in spec.items():
            if key in ("volumen", "volume", "indhold", "størrelse", "stoerrelse"):
                volume_cl = to_volume_cl(val)
                break

    if volume_cl is None:
        volume_cl = to_volume_cl(strip_tags(body_html) or None)

    specs = table_rows(body_html)
    abv = None
    for key, val in specs.items():
        if abv is None and key in ("alkohol", "alkoholprocent", "abv", "styrke"):
            abv = to_abv(val)
    if abv is None:
        abv = to_abv(strip_tags(body_html) or None) or to_abv(title)
    # Sanity-loft 2026-12-19: Zafra 21 fik 21000 cl — fallback-teksten
    # ("210 liters fade") blev tolket som flaskestørrelse. Butikkens største
    # flaske er 450 cl; alt derover er parser-fejl -> NULL (tryggere end forkert).
    if volume_cl is not None and volume_cl > 450:
        print(f"  ! Volumen {volume_cl} cl mistænkelig (>450) for '{title[:40]}' — sættes til NULL (tjek spec-tabel)")
        volume_cl = None
    return volume_cl, abv


def description_from_body(body_html: str | None) -> str | None:
    """Beskrivelse = body_html renset for tags. Spec-tabellen bliver en del af
    teksten (land/volumen/alkohol er reelle facts og skader ikke), men
    HTML-koder og lim-ord fjernes via clean_description."""
    return clean_description(strip_tags(body_html) or None)


def main() -> None:
    session = requests.Session()
    rows = []
    seen_handles: set[str] = set()
    for ci, coll in enumerate(COLLECTIONS):
        # Høflighedspause mellem kollektioner: Shopify IP-throttle slår
        # typisk til efter de første 1-2 requests — 10 s gør en forskel.
        if ci > 0:
            time.sleep(10)
        page = 1
        while True:
            url = f"{BASE}/collections/{coll}/products.json?page={page}&limit={PAGE_LIMIT}"
            # 429 = enten side ud over katalog-slut (Shopify-quirke) ELLER
            # IP-throttle (krop: 'local_rate_limited', varer minutter).
            # Strategi: paginér KUN videre ved fuld side (limit respekteres —
            # 45 kom på én side med limit=250), så katalog-slut-429 opstår aldrig;
            # ethvert 429 her er derfor throttle -> lang backoff + retry.
            products = None
            # 5 forsøg: Shopify IP-throttle kan vare minutter — hvis vi
            # allerede er i gang, er en enkelt længere pause ofte nok.
            for attempt in range(1, 6):
                r = session.get(url, headers=HEADERS, timeout=30)
                if r.status_code != 429:
                    break
                wait = 45 * attempt
                print(f"  {coll} side {page}: 429 throttle — venter {wait} s (forsøg {attempt}/5)")
                time.sleep(wait)
            else:
                print(f"  {coll}: fortsat throttlet efter 5 forsøg — springer kollektionen over (kør scriptet igen om lidt)")
                break  # ud af while -> næste kollektion (continue ville loope samme side!)
            r.raise_for_status()
            try:
                products = r.json().get("products", [])
            except (json.JSONDecodeError, ValueError):
                print(f"  ! {coll} side {page}: ugyldig JSON — stopper")
                break
            if not products:
                break
            print(f"  {coll} side {page}: {len(products)} produkter")
            for p in products:
                handle = p.get("handle", "")
                if not handle:
                    continue
                if handle in seen_handles:
                    continue  # samme produkt i flere kollektioner
                product_url = f"{BASE}/products/{handle}"
                if not is_product_url(product_url):
                    continue
                variants = p.get("variants") or []
                v0 = variants[0] if variants else {}
                # Shopify price er punktum-decimal-streng; available er bool (aldrig NULL)
                price = to_float(str(v0.get("price", "")) or p.get("price", ""))
                available = v0.get("available")
                in_stock = bool(available) if isinstance(available, bool) else bool(v0.get("available") is not False)
                body_html = p.get("body_html")
                title = (p.get("title") or "").strip()
                volume_cl, abv = spec_volume_abv(title, body_html)
                image = p.get("image") or {}
                image_src = image.get("src") if isinstance(image, dict) else None
                if not image_src:
                    # Fallback: images-listen (nogle shops mangler 'image'-noden)
                    for img in p.get("images") or []:
                        if isinstance(img, dict) and img.get("src"):
                            image_src = img["src"]
                            break
                seen_handles.add(handle)
                rows.append({
                    "name": title,
                    "url": product_url,
                    "price_dkk": price,
                    "in_stock": in_stock,
                    "volume_cl": volume_cl,
                    "abv": abv,
                    "image_url": image_src,
                    "description": description_from_body(body_html),
                    "ean": to_ean(v0.get("sku")),
                })
            # Kun paginér ved FULD side: limit-param respekteres af butikken
            # (verificeret: 45 produkter på side 1 med limit=250), så en delvis
            # side er sidste side — og side+1 ville kun give et kunstigt 429.
            if len(products) < PAGE_LIMIT:
                break
            page += 1
            time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Østerbro Vin", "stg_osterbrovin_dk", "https://osterbrovin.dk",
        rows, str(OUT),
        extra_notes="Shopify products.json. Billeder: cdn.shopify.com (allerede i remotePatterns). "
                    "in_stock fra variants[0].available (bool, aldrig NULL).",
    )
    # Kort sanity-print før Jonas kører import
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")


if __name__ == "__main__":
    main()
