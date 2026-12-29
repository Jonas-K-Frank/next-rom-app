#!/usr/bin/env python3
"""Vinhuset.dk scraper — Shopify (søster til osterbrovin.py/dahls.py).

Quirks (rekognosceret 2026-12-07):
- Platform: Shopify. Rom-kategori: /collections/rom (47 produkter inkl.
  3 kalendere/multi-flaske, som ekskluderes af EXCLUDE_PAT → 44 rækker).
  Den kuraterede kollektion 'rom-med-fylde-varme-og-karakter' indeholder
  præcis de samme 44 — men 'rom' er den kanoniske kategori, så den
  bruges for fremtidssikrede månedlige opdateringer.
- Volumen står NÆSTEN ALDRIG i titlen men i body_html-førsteoverskrift
  (fx "Lazy Dodo ... 40% · 70 cl") → parseorden: body_html først for
  volumen, TITEL først for ABV (titler bærer "- 40%", "- 41,3%" osv.).
  NB: Dette er OMVENDT af Østerbro-reglen — her er det TABELLEN/
  body_html der er sandhedsbærer for volumen. Verificér ved tvivl.
- image-noden kan mangle — billeder ligger i images[] (cdn.shopify.com,
  allerede i remotePatterns → intet deploy nødvendigt).
- Priser er punktum-decimal-strenge ("349.00"); available er bool.
- Titler kan have smagsvarianter med lav ABV (Bacardi Razz 27%,
  Coconut 27%, Aluna 37,5%) — ægte katalogprodukter, behold dem.
- Solbærrom (Oskar Davidsen 21%) er butikkens egen rom-hylde → med.

Kør:  python3.11 scripts/scrape/vinhuset.py   (NB: kræver Python 3.10+)
Output: scripts/import/vinhuset_import.sql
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

BASE = "https://vinhuset.dk"
COLLECTIONS = ("rom",)
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "vinhuset_import.sql"
PAGE_LIMIT = 250

EXCLUDE_PAT = re.compile(
    r"(smagekasse|julekalender|advent|24\s*days\s*of\s*rum|calendar|kalender|"
    r"\d+\s*x\s*\d+\s*(cl|ml)|gaveæske|gavekasse|pakke\s*med|the\s*rum\s*box)",
    re.I,
)


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"</(p|div|tr|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def main() -> None:
    session = requests.Session()
    rows = []
    seen_handles: set[str] = set()
    excluded = []
    for coll in COLLECTIONS:
        page = 1
        while True:
            url = f"{BASE}/collections/{coll}/products.json?page={page}&limit={PAGE_LIMIT}"
            products = None
            for attempt in range(1, 4):
                r = session.get(url, headers=HEADERS, timeout=30)
                if r.status_code != 429:
                    break
                wait = 30 * attempt
                print(f"  {coll} side {page}: 429 throttle — venter {wait} s (forsøg {attempt}/3)")
                time.sleep(wait)
            else:
                print(f"  {coll}: fortsat throttlet — springer over (kør igen senere)")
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
                title = (p.get("title") or "").strip()
                if EXCLUDE_PAT.search(title):
                    excluded.append(title)
                    continue
                variants = p.get("variants") or []
                v0 = variants[0] if variants else {}
                price = to_float(str(v0.get("price", "")) or "")
                available = v0.get("available")
                in_stock = bool(available) if isinstance(available, bool) else (v0.get("available") is not False)
                body_html = p.get("body_html")
                # OMVENDT Østerbro-regel: volumen fra body_html (h2 bærer "40% · 70 cl"),
                # ABV fra titlen først, derefter body_html.
                body_text = strip_tags(body_html)
                volume_cl = to_volume_cl(body_text) or to_volume_cl(title)
                abv = to_abv(title) or to_abv(body_text)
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
                    "description": clean_description(body_text or None),
                    "ean": to_ean(v0.get("sku")),
                })
            if len(products) < PAGE_LIMIT:
                break
            page += 1
            time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Vinhuset", "stg_vinhuset_dk", BASE,
        rows, str(OUT),
        extra_notes="Shopify products.json (kollektion 'rom', kalendere ekskluderet). "
                    "Billeder: cdn.shopify.com (allerede i remotePatterns). "
                    "Volumen fra body_html-h2 (OMVENDT Østerbro-regel), ABV fra titel.",
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")
    if excluded:
        print(f"  Ekskluderet (multi-flaske/ikke-katalog): {len(excluded)}")
        for n in excluded:
            print(f"    - {n}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")
        print("  Navne-quiz (til krydssalgskontrol):")
        for r in rows:
            print(f"    {r['name']}")


if __name__ == "__main__":
    main()
