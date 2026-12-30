#!/usr/bin/env python3
"""Rombo.dk scraper — Shopify products.json + produktspecifikationer.

Quirks (2026-12/30):
- GET /collections/rom/products.json?limit=250&page=N (250 pr. side).
- Felter: title, vendor, product_type, tags, body_html (beskrivelse),
  images[0].src, variants[0].price ("399.00") + variants[0].available.
- Volumen/ABV parses fra title, body_html og tags. Explicit ABV prioriteres,
  så fx '100% melasse' ikke overskriver tags som '47% ABV'.
- Manglende volumen/ABV beriges fra produktsidens synlige specifikationer.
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
    dedupe_rows, is_product_url, parse_product_specs, to_abv,
    to_abv_from_product_text, to_float, to_ean, to_volume_cl,
    to_volume_from_product_text, write_import_sql,
)

BASE = "https://rombo.dk"
COLLECTION = "https://rombo.dk/collections/rom/products.json"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "rombo_import.sql"


def fetch_product_specs(
    session: requests.Session, url: str
) -> dict[str, float | None]:
    """Hent specifikationer med rolig rate og retry ved Shopify-throttle."""
    empty = {"volume_cl": None, "abv": None}
    for attempt, wait in enumerate((0, 30, 60, 90), start=1):
        if wait:
            print(f"  … 429: venter {wait}s før forsøg {attempt}: {url}")
            time.sleep(wait)
        try:
            response = session.get(url, timeout=30)
            if response.status_code == 429:
                continue
            response.raise_for_status()
            return parse_product_specs(response.text)
        except requests.RequestException as error:
            print(f"  ! Specifikationer {url}: {error}")
            return empty
    print(f"  ! Specifikationer {url}: 429 efter 4 forsøg")
    return empty


def enrich_missing_specs(rows: list[dict], session: requests.Session) -> None:
    """Hent kun produktsider for rækker, hvor volumen eller ABV stadig mangler."""
    missing = [
        row for row in rows
        if row["volume_cl"] is None or row["abv"] is None
    ]
    print(f"  Henter specifikationer for {len(missing)} rækker…")
    for index, row in enumerate(missing, 1):
        specs = fetch_product_specs(session, row["url"])
        if row["volume_cl"] is None and specs["volume_cl"] is not None:
            row["volume_cl"] = specs["volume_cl"]
        if row["abv"] is None and specs["abv"] is not None:
            row["abv"] = specs["abv"]
        if index % 25 == 0:
            print(f"  … specifikationer {index}/{len(missing)}")
        time.sleep(1.0)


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
            tags = " ".join(str(tag) for tag in (p.get("tags") or []))
            text_pool = f"{full_name} {body} {tags}".strip()
            volume_cl = (
                to_volume_cl(full_name)
                or to_volume_from_product_text(text_pool)
                or to_volume_cl(tags)
            )
            images = p.get("images") or []
            rows.append({
                "name": full_name,
                "url": url,
                "price_dkk": to_float(str(variant.get("price", ""))),
                "in_stock": bool(variant.get("available")),
                "volume_cl": volume_cl,
                "abv": to_abv_from_product_text(text_pool) or to_abv(full_name),
                "image_url": images[0].get("src") if images else None,
                "description": body or None,
                "ean": to_ean(variant.get("sku")),
            })
        if len(products) < 250:
            break
        page += 1
        time.sleep(0.3)

    enrich_missing_specs(rows, session)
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
