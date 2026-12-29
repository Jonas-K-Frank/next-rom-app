#!/usr/bin/env python3
"""Føtex (foetex.dk) scraper — Salling Group, Nuxt med tom HTML, data i Algolia.

Quirks (vidensbase):
- Algolia: app-id DRP4O45G5T, offentlig search-key
  f3a34fc94874579eaf3cd39fef660948, indeks prod_FOETEX_PRODUCTS.
- POST /1/indexes/prod_FOETEX_PRODUCTS/query med filters
  cfh_levels.lvl2:"Drikkevarer > Spiritus og likør > Rom".
- Navne er GENERISKE ("Hvid rom") -> kombiner ALTID brand + navn; tilføj ABV
  til navnet ved samme-navn-kollisioner (Havana Club Gylden rom 37,5% vs 45%).
- Felter: sales_price, net_content, ABV i specifications[], active_gtin,
  is_in_stock_online, brand.
- GTIN (EAN) tilgængelig -> fremtidig stregkode-matchning.

Kør:  python3 scripts/scrape/foetex.py
Output: scripts/import/foetex_import.sql
"""

import json
import sys
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import dedupe_rows, to_float, to_volume_cl, to_abv, to_ean, write_import_sql

APP_ID = "DRP4O45G5T"
SEARCH_KEY = "f3a34fc94874579eaf3cd39fef660948"
INDEX = "prod_FOETEX_PRODUCTS"
URL = f"https://{APP_ID.lower()}-dsn.algolia.net/1/indexes/{INDEX}/query"
FILTER = 'cfh_levels.lvl2:"Drikkevarer > Spiritus og likør > Rom"'
OUT = Path(__file__).resolve().parents[1] / "import" / "foetex_import.sql"


def get_abv(hit: dict) -> float | None:
    # 2026-12: specifications er nu en JSON-STRENG med [{label, features:[...]}]
    specs = hit.get("specifications") or []
    if isinstance(specs, str):
        try:
            specs = json.loads(specs)
        except json.JSONDecodeError:
            return None
    for spec in specs:
        if not isinstance(spec, dict):
            continue
        label = str(spec.get("label", "") or spec.get("name", "")).lower()
        if "alkohol" in label or "vol" in label or "abv" in label:
            if "value" in spec:
                return to_abv(str(spec.get("value", "")))
            for feat in spec.get("features", []) or []:
                if isinstance(feat, dict) and feat.get("code") == "PercentageOfAlcohol":
                    return to_abv(str(feat.get("value", "")) + "%")
        for feat in spec.get("features", []) or []:
            if isinstance(feat, dict) and feat.get("code") == "PercentageOfAlcohol":
                return to_abv(str(feat.get("value", "")) + "%")
    return None


def build_name(hit: dict) -> str:
    brand = (hit.get("brand") or "").strip()
    name = (hit.get("name") or "").strip()
    full = f"{brand} {name}".strip() if brand and brand.lower() not in name.lower() else name
    return full


def main() -> None:
    hits = []
    page = 0
    while True:
        payload = {
            "params": f"filters={FILTER}",
            "hitsPerPage": 100,
            "page": page,
        }
        r = requests.post(
            URL,
            headers={
                "X-Algolia-Application-Id": APP_ID,
                "X-Algolia-API-Key": SEARCH_KEY,
                "Content-Type": "application/json",
            },
            data=json.dumps(payload),
            timeout=30,
        )
        r.raise_for_status()
        data = r.json()
        batch = data.get("hits", [])
        hits.extend(batch)
        print(f"  Algolia side {page}: {len(batch)} hits (total est. {data.get('nbHits')})")
        if page + 1 >= data.get("nbPages", 1):
            break
        page += 1

    rows = []
    # ABV i navnet ved samme-navn-kollisioner
    from collections import Counter
    base_names = [build_name(h) for h in hits]
    collisions = {n for n, c in Counter(base_names).items() if c > 1}
    for hit, base in zip(hits, base_names):
        name = base
        abv = get_abv(hit)
        if base in collisions and abv is not None:
            name = f"{base} {str(abv).replace('.', ',')}%"
        net = str(hit.get("net_content", "") or "")
        unit = str(hit.get("net_content_unit_of_measure", "") or "")
        vol = to_volume_cl(f"{net} {unit}".strip()) or to_volume_cl(base)
        image = hit.get("image_primary") or hit.get("image") or hit.get("image_url")
        if image and not image.startswith("http"):
            image = "https://digitalassets.sallinggroup.com/" + image.lstrip("/")
        url = hit.get("product_url") or hit.get("canonical_url") or hit.get("url")
        if url and not url.startswith("http"):
            url = "https://foetex.dk" + url
        rows.append({
            "name": name,
            "url": url,
            "price_dkk": to_float(str(hit.get("sales_price", ""))),
            "in_stock": bool(hit.get("is_in_stock_online")),
            "volume_cl": vol,
            "abv": abv,
            "image_url": image,
            "description": None,
            "ean": to_ean(hit.get("active_gtin")),
        })

    rows = [r for r in rows if r["name"] and r["url"]]
    rows = dedupe_rows(rows)
    gtins = sum(1 for r in rows if r.get("ean"))
    write_import_sql(
        "Føtex", "stg_foetex_dk", "https://foetex.dk",
        rows, str(OUT),
        extra_notes=f"EAN/GTIN gemt i staging for {gtins}/{len(rows)} rækker (til stregkode-fusion). ABV tilføjet til navn ved kollisioner.",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")


if __name__ == "__main__":
    main()
