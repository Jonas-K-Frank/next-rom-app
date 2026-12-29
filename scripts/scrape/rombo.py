#!/usr/bin/env python3
"""Rombo.dk scraper — Shopify. Ingen HTML-parsing: bruger /collections/rom/products.json.

Quirks (2026-12):
- GET /collections/rom/products.json?limit=250&page=N (250 pr. side).
- Felter: title, vendor, product_type, tags, body_html (beskrivelse),
  images[0].src, variants[0].price ("399.00") + variants[0].available.
- Volumen/ABV parses fra title + body_html (ligesom andre shops).
- URL: https://rombo.dk/products/<handle>

Kør:  python3 scripts/scrape/rombo.py
Output: scripts/import/rombo_import.sql
"""

import html as htmllib
import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    dedupe_rows, is_product_url, to_abv, to_float, to_ean, to_volume_cl,
    write_import_sql,
)

BASE = "https://rombo.dk"
COLLECTION = "https://rombo.dk/collections/rom/products.json"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "rombo_import.sql"


def main() -> None:
    session = requests.Session()
    session.headers.update(HEADERS)
    rows = []
    page = 1
    while True:
        r = session.get(COLLECTION, params={"limit": 250, "page": page}, timeout=30)
        r.raise_for_status()
        products = r.json().get("products", [])
        print(f"  Shopify side {page}: {len(products)} produkter")
        if not products:
            break
        for p in products:
            url = f"{BASE}/products/{p.get('handle')}"
            if not is_product_url(url):
                continue
            variant = (p.get("variants") or [{}])[0]
            title = (p.get("title") or "").strip()
            vendor = (p.get("vendor") or "").strip()
            full_name = f"{vendor} {title}".strip() if vendor and vendor.lower() not in title.lower() else title
            body = re.sub(r"<[^>]+>", " ", p.get("body_html") or "")
            body = htmllib.unescape(re.sub(r"\s+", " ", body)).strip()
            text_pool = f"{full_name} {body}"
            images = p.get("images") or []
            rows.append({
                "name": full_name,
                "url": url,
                "price_dkk": to_float(str(variant.get("price", ""))),
                "in_stock": bool(variant.get("available")),
                "volume_cl": to_volume_cl(text_pool),
                "abv": to_abv(text_pool),
                "image_url": images[0].get("src") if images else None,
                "description": body or None,
                "ean": to_ean(variant.get("sku")),
            })
        if len(products) < 250:
            break
        page += 1
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    write_import_sql(
        "Rombo.dk", "stg_rombo_dk", BASE,
        rows, str(OUT),
        extra_notes=f"Shopify products.json. Uden volumen: {n_vol}, uden ABV: {n_abv}.",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}")


if __name__ == "__main__":
    main()
