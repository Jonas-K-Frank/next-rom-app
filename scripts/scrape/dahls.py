#!/usr/bin/env python3
"""Dahlsvinhandel.dk scraper — Shopify (søster til osterbrovin.py).

Quirks (rekognosceret 2026-12-07):
- Shop på trods af 18+-port på forsiden: /collections/rom/products.json
  svarer (verificeret 200 i browser; IP-throttle 429 ved hurtige requests,
  krop 'local_rate_limited' — samme lærdom som Østerbro Vin).
- Kategori-URL er /collections/rom (IKKE /rom/ — den giver tomt).
- Nav-menuen viser kun 'Rom' som kategori; flere rom-kollektioner (cachaca,
  brand-kollektioner) kan findes via /collections.json ved næste runde —
  kør ALTID rekognoscering af kollektioner FØR ukritisk genbrug af listen.
- Felter forventes som standard-Shopify: title, handle, variants[0].price
  (punktum-decimal), variants[0].available (bool), image.src (cdn.shopify.com
  — allerede i remotePatterns), body_html med evt. spec-tabel.
- Østerbro-lærdom indbygget: volumen/ABV parses fra TITLEN først,
  spec-tabel i body_html er kun fallback (butikstabeller kan lyve om
  varianter!).

Kør:  python3.11 scripts/scrape/dahls.py   (NB: kræver Python 3.10+)
Output: scripts/import/dahls_import.sql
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

BASE = "https://dahlsvinhandel.dk"
# Rekognosceret 2026-12-07: kun 'rom' er verificeret fra nav-menuen.
# Udvid listen efter at have læst /collections.json (se docstring).
COLLECTIONS = ("rom",)
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "dahls_import.sql"
PAGE_LIMIT = 250


def strip_tags(fragment: str | None) -> str:
    """HTML -> tekst: unescape entities, fjern tags."""
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"</(p|div|tr|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def table_rows(body_html: str | None) -> dict[str, str]:
    """Parse spec-tabel i body_html til {'volumen': '70 cl', 'alkohol': '40%'}."""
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
    """Volumen/ABV fra TITLEN først (Østerbro-lærdom: butikstabeller lyver
    om varianter), derefter spec-tabel, derefter ren body-tekst."""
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
    return volume_cl, abv


def description_from_body(body_html: str | None) -> str | None:
    return clean_description(strip_tags(body_html) or None)


def main() -> None:
    session = requests.Session()
    rows = []
    seen_handles: set[str] = set()
    for coll in COLLECTIONS:
        page = 1
        while True:
            url = f"{BASE}/collections/{coll}/products.json?page={page}&limit={PAGE_LIMIT}"
            # 429 = throttle (krop 'local_rate_limited', minutter) — katalog-
            # slut-429 opstår ikke da vi kun paginerer ved fuld side.
            products = None
            for attempt in range(1, 4):
                r = session.get(url, headers=HEADERS, timeout=30)
                if r.status_code != 429:
                    break
                wait = 30 * attempt
                print(f"  {coll} side {page}: 429 throttle — venter {wait} s (forsøg {attempt}/3)")
                time.sleep(wait)
            else:
                print(f"  {coll}: fortsat throttlet efter 3 forsøg — springer over (kør igen senere)")
                break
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
                if not handle or handle in seen_handles:
                    continue
                product_url = f"{BASE}/products/{handle}"
                if not is_product_url(product_url):
                    continue
                variants = p.get("variants") or []
                v0 = variants[0] if variants else {}
                price = to_float(str(v0.get("price", "")) or p.get("price", ""))
                available = v0.get("available")
                in_stock = bool(available) if isinstance(available, bool) else (v0.get("available") is not False)
                body_html = p.get("body_html")
                title = (p.get("title") or "").strip()
                volume_cl, abv = spec_volume_abv(title, body_html)
                image = p.get("image") or {}
                image_src = image.get("src") if isinstance(image, dict) else None
                if not image_src:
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
            if len(products) < PAGE_LIMIT:
                break
            page += 1
            time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Dahls Vinhandel", "stg_dahls_dk", BASE,
        rows, str(OUT),
        extra_notes="Shopify products.json. Billeder: cdn.shopify.com (allerede i remotePatterns). "
                    "in_stock fra variants[0].available (bool, aldrig NULL). "
                    "Kun 'rom'-kollektionen verificeret — udvid via /collections.json senere.",
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")
        print("  Navne-quiz (første 30, til krydssalgskontrol):")
        for r in rows[:30]:
            print(f"    {r['name']}")


if __name__ == "__main__":
    main()
