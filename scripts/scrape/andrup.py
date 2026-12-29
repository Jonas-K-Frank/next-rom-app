#!/usr/bin/env python3
"""Andrupvin.dk scraper — Magento 2 + TRIC OSearch (ren JSON-API).

Quirks (rekognosceret 2026-12-07):
- Kategorisiden /spiritus/rom er Alpine.js-renderet, MEN katalogdata
  leveres af OSearch-API'en: GET /osearch/products/?cat=175&store=1
  &pageSize=100&sort[bestsellers]=desc → ÉN JSON med ALLE 51 rom
  (pageSize sætter vi selv — ingen paginering nødvendig).
- Felter pr. item: name (indholder volumen, fx "70 cl" og ofte ABV),
  product_url, price (rabatpris, tal), regular_price, sku (= EAN!),
  short_description (HTML), list_image (res.cloudinary.com — NYT
  billededomæne, kræver remotePatterns), land_value.
- INGEN lagerstatus i API'en → in_stock=TRUE antaget (som Uhrskov;
  prices.in_stock er NOT NULL, aldrig NULL).
- Navne slutter ofte med mellemrum ("Ron Bucanero Gold 70 cl ") — strip().
- Multi-flaske-produkter (kalendere/smagekasser) ekskluderes i scraperen:
  "Rom Julekalender", "24 Days Of Rum", "10 x 5 CL" varer osv.

Kør:  python3.11 scripts/scrape/andrup.py   (NB: kræver Python 3.10+)
Output: scripts/import/andrup_import.sql
"""

import html as html_mod
import json
import re
import sys
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, is_product_url, to_abv, to_ean, to_volume_cl, write_import_sql

BASE = "https://www.andrupvin.dk"
# cat=175 = /spiritus/rom (verificeret mod kategorisidens OsearchInitialData)
API = f"{BASE}/osearch/products/?cat=175&store=1&pageSize=100&sort%5Bbestsellers%5D=desc"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "andrup_import.sql"

# Multi-flaske/ikke-katalog (aftalt regel: kalendere/smagekasser/kasser udelades)
EXCLUDE_PAT = re.compile(
    r"(smagekasse|julekalender|advent|24\s*days\s*of\s*rum|calendar|"
    r"\d+\s*x\s*\d+\s*(cl|ml)|gaveæske|gavekasse|pakke\s*med|cigar)",
    re.I,
)


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"</(p|div|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def main() -> None:
    r = requests.get(API, headers=HEADERS, timeout=30)
    r.raise_for_status()
    data = r.json()
    items = data.get("items", [])
    print(f"OSearch-API: {len(items)} items (items_count={data.get('items_count')}, pages={data.get('pages')})")

    rows = []
    excluded = []
    for it in items:
        name = (it.get("name") or "").strip()
        url = (it.get("product_url") or "").strip()
        if not name or not url or not is_product_url(url):
            continue
        if EXCLUDE_PAT.search(name):
            excluded.append(name)
            continue
        price = it.get("price")
        if price is None and it.get("min_price") is not None:
            price = it.get("min_price")
        # API'en har ingen lagerstatus → TRUE antaget (prices.in_stock er NOT NULL)
        in_stock = True
        volume_cl = to_volume_cl(name)
        abv = to_abv(name) or to_abv(strip_tags(it.get("short_description")))
        image = (it.get("list_image") or "").strip() or None
        desc = clean_description(strip_tags(it.get("short_description")) or None)
        rows.append({
            "name": name,
            "url": url,
            "price_dkk": float(price) if price is not None else None,
            "in_stock": in_stock,
            "volume_cl": volume_cl,
            "abv": abv,
            "image_url": image,
            "description": desc,
            "ean": to_ean(it.get("sku")),
        })

    rows = dedupe_rows(rows)
    write_import_sql(
        "Andrup Vin", "stg_andrup_dk", BASE,
        rows, str(OUT),
        extra_notes="OSearch JSON-API (cat=175). Billeder: res.cloudinary.com — TILFØJ i remotePatterns. "
                    "in_stock=TRUE antaget (API har ingen lagerstatus). SKU=EAN gemt i staging (renset via to_ean).",
    )
    n_vol = sum(1 for r_ in rows if r_["volume_cl"] is None)
    n_abv = sum(1 for r_ in rows if r_["abv"] is None)
    n_img = sum(1 for r_ in rows if not r_["image_url"])
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")
    if excluded:
        print(f"  Ekskluderet (multi-flaske/ikke-katalog): {len(excluded)}")
        for n in excluded:
            print(f"    - {n}")
    if rows:
        prices = [r_["price_dkk"] for r_ in rows if r_["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")
        print("  Navne-quiz (til krydssalgskontrol):")
        for r_ in rows:
            print(f"    {r_['name']}")


if __name__ == "__main__":
    main()
