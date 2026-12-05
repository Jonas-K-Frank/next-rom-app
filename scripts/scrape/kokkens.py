#!/usr/bin/env python3
"""Kokkensvinhus.dk scraper — WooCommerce.

Quirks (vidensbase):
- Katalog: /produkt-kategori/rom/page/1-5/, 60 pr. side (~184 rom).
- Produktsider har JSON-LD Product-node: navn, url, description, sku,
  offers (price, availability). Brug den.
- Volumen sjældent oplyst -> NULL.
- Billeder via og:image.
- in_stock fra offers.availability ("InStock"/"OutOfStock").

Kør:  python3 scripts/scrape/kokkens.py
Output: scripts/import/kokkens_import.sql
"""

import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import coerce_stock, dedupe_rows, is_product_url, to_float, write_import_sql

BASE = "https://www.kokkensvinhus.dk"
CATALOG = "https://www.kokkensvinhus.dk/produkt-kategori/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "kokkens_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def jsonld_products(html: str) -> list[dict]:
    """Find alle JSON-LD Product-noder (application/ld+json)."""
    out = []
    for m in re.finditer(r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>', html, re.S):
        try:
            data = json.loads(m.group(1))
        except json.JSONDecodeError:
            continue
        items = data if isinstance(data, list) else [data]
        for item in items:
            if not isinstance(item, dict):
                continue
            if item.get("@type") in ("Product", ["Product"]):
                out.append(item)
            # graph (@graph-brug)
            for sub in item.get("@graph", []) if isinstance(item.get("@graph"), list) else []:
                if isinstance(sub, dict) and sub.get("@type") in ("Product", ["Product"]):
                    out.append(sub)
    return out


def main() -> None:
    session = requests.Session()
    product_urls = []
    for page in range(1, 12):
        try:
            html = get(f"{CATALOG}/page/{page}/", session)
        except requests.HTTPError as e:
            if e.response is not None and e.response.status_code == 404:
                break  # katalog slut
            raise
        # 2026-12: produktsider ligger nu under /shop/ (tidligere /produkt/)
        links = re.findall(r'href="(' + re.escape(BASE) + r'/(?:produkt|shop)/[^"]+)"', html)
        new = [u for u in links if u not in product_urls and is_product_url(u)]
        product_urls.extend(new)
        print(f"  Katalogside {page}: {len(new)} nye produktlinks")
        if not new:
            break
        time.sleep(0.5)

    rows = []
    for i, url in enumerate(product_urls, 1):
        try:
            html = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue
        prods = jsonld_products(html)
        if not prods:
            continue
        p = prods[0]
        offers = p.get("offers") or {}
        if isinstance(offers, list):
            offers = offers[0] if offers else {}
        price = to_float(str(offers.get("price", "")) or p.get("price", ""))
        avail = offers.get("availability", "")
        in_stock = True if "instock" in str(avail).lower() else (False if "outofstock" in str(avail).lower() else coerce_stock(avail))
        m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html)
        rows.append({
            "name": (p.get("name") or "").strip(),
            "url": p.get("url") or url,
            "price_dkk": price,
            "in_stock": bool(in_stock),
            "volume_cl": None,  # sjældent oplyst hos Kokkens
            "abv": None,
            "image_url": m_img.group(1) if m_img else None,
            "description": p.get("description"),
        })
        if i % 25 == 0:
            print(f"  {i}/{len(product_urls)}")
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Kokkens Vinhus", "stg_kokkensvinhus_dk", "https://www.kokkensvinhus.dk",
        rows, str(OUT),
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")


if __name__ == "__main__":
    main()
