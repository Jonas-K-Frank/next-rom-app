#!/usr/bin/env python3
"""Spitus.dk scraper — WordPress/WooCommerce.

Strategi (2026-12):
- Katalog-HTML /produkt-kategori/rom/?paged=N giver produkt-slugs.
- Produktdata hentes via WooCommerce Store-API:
  /wp-json/wc/store/products?slug=<slug> (ingen HTML-scraping).
- Pris ligger i prices.price i ØRE (35900 = 359,00 kr).

Kør:  python3 scripts/scrape/spitus.py
Output: scripts/import/spitus_import.sql
"""

import html as htmllib
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    dedupe_rows, is_product_url, to_abv, to_abv_from_product_text, to_float,
    to_ean, to_volume_cl, to_volume_from_product_text, write_import_sql,
)

BASE = "https://spitus.dk"
API = "https://spitus.dk/wp-json/wc/store/products"
ROM_CATEGORY = 106  # "rom-spiritus" (child of spiritus=92), ~357 produkter
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "spitus_import.sql"


def main() -> None:
    session = requests.Session()
    rows = []
    page = 1
    while True:
        r = session.get(
            API,
            params={"category": ROM_CATEGORY, "per_page": 100, "page": page},
            headers=HEADERS, timeout=30,
        )
        r.raise_for_status()
        prods = r.json()
        print(f"  Store-API side {page}: {len(prods)} produkter (total {r.headers.get('X-WP-Total')})")
        if not prods:
            break
        for p in prods:
            url = p.get("permalink") or ""
            if not is_product_url(url):
                continue
            name = htmllib.unescape((p.get("name") or "")).strip()
            # prices.price er i øre
            ore = p.get("prices", {}).get("price")
            price = (int(ore) / 100) if ore not in (None, "") else None
            # fuld description (ikke short_description) indeholder volumen/ABV
            desc = re.sub(r"<[^>]+>", " ", p.get("description") or p.get("short_description") or "")
            desc = htmllib.unescape(re.sub(r"\s+", " ", desc)).strip() or None
            text_pool = f"{name} {desc or ''}"
            images = p.get("images") or []
            rows.append({
                "name": name,
                "url": url,
                "price_dkk": price,
                "in_stock": bool(p.get("is_in_stock")),
                "volume_cl": to_volume_cl(name) or to_volume_from_product_text(text_pool),
                "abv": to_abv_from_product_text(text_pool) or to_abv(name),
                "image_url": images[0].get("src") if images else None,
                "description": desc,
                "ean": to_ean(p.get("sku")),
            })
        if len(prods) < 100:
            break
        page += 1
        time.sleep(0.2)

    rows = dedupe_rows(rows)
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    write_import_sql(
        "Spitus.dk", "stg_spitus_dk", BASE,
        rows, str(OUT),
        extra_notes=f"WooCommerce Store-API. Uden volumen: {n_vol}, uden ABV: {n_abv}.",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}")


if __name__ == "__main__":
    main()
