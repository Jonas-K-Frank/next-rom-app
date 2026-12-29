#!/usr/bin/env python3
"""Supervin (supervin.dk) scraper — Algolia (samme mønster som Føtex).

Quirks (recon 2026-12-12, scripts/import/recon/etape2/supervin_algolia_test.json):
- Sitet er client-renderet (Nuxt/Drupal), men kataloget ligger i Algolia:
  AppID 5G37W5YM1S, readonly key cf4d7c9554e9ce64ed828a35704ce85d,
  indeks Products_dk, filter facet_types:"Rom" (verificeret).
- Felter pr. hit: title[0].value / field_product (navn), producer,
  price_table.pricings[0].inc (pris inkl. moms; 'discount' ignoreres —
  vi tager altid den aktuelle pris), commerce_stock_bool (1/0),
  content_label ("70 cl"), alcohol (ABV), product_image_large/thumb,
  product_sku (EAN!), node_path (produkt-slug), body_short (beskrivelse).
- URL: Algolia leverer IKKE produkt-URL — node_path skal kombineres med
  et ukendt sti-prefix. Scriptet løser det selv: prøver kandidat-mønstre
  mod første produkt (200 = fundet) og bruger mønstret for alle.
- Navne er fulde produktnavne (ikke generiske som Føtex) — producer
  præfikses KUN hvis ikke allerede i navnet.

Kør:  python3 scripts/scrape/supervin.py
Output: scripts/import/supervin_import.sql
"""

import re
import sys
import time
from pathlib import Path
from urllib.parse import quote

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import to_abv, to_ean, to_float, to_volume_cl, write_import_sql

BASE = "https://supervin.dk"
ALGOLIA = "https://5g37w5ym1s-dsn.algolia.net/1/indexes/Products_dk/query"
HEADERS = {
    "X-Algolia-Application-Id": "5G37W5YM1S",
    "X-Algolia-API-Key": "cf4d7c9554e9ce64ed828a35704ce85d",
    "Content-Type": "application/json",
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
}
URL_PATTERNS = [
    "{base}/{node_path}",
    "{base}/produkt/{node_path}",
    "{base}/product/{node_path}",
    "{base}/da/produkt/{node_path}",
    "{base}/da-dk/produkt/{node_path}",
    "{base}/spiritus/{node_path}",
]
OUT = Path(__file__).resolve().parents[1] / "import" / "supervin_import.sql"


def query_page(session: requests.Session, hits_per_page: int = 1000) -> list[dict]:
    params = (
        "query=&hitsPerPage=1000&filters="
        + quote('facet_types:"Rom"')
        + "&attributesToRetrieve=title,field_product,producer,price_table,"
        "commerce_stock_bool,content_label,alcohol,product_image_large,"
        "product_image_thumb,product_sku,node_path,body_short"
    )
    r = session.post(ALGOLIA, headers=HEADERS, json={"params": params}, timeout=30)
    r.raise_for_status()
    data = r.json()
    return data.get("hits", [])


def resolve_url_pattern(session: requests.Session, node_path: str) -> str | None:
    """Find det URL-mønster der giver 200 for det første produkt."""
    for pattern in URL_PATTERNS:
        url = pattern.format(base=BASE, node_path=node_path)
        try:
            r = session.head(url, headers={"User-Agent": HEADERS["User-Agent"]},
                             timeout=15, allow_redirects=True)
            if r.status_code == 200:
                return pattern
        except requests.RequestException:
            continue
    return None


def main() -> None:
    session = requests.Session()
    print("Supervin: henter rom-hits fra Algolia…")
    hits = query_page(session)
    print(f"  {len(hits)} hits med facet_types=Rom")

    if not hits:
        raise SystemExit("Ingen hits — tjek filter/API-nøgle.")

    pattern = resolve_url_pattern(session, hits[0].get("node_path", ""))
    if pattern:
        print(f"  URL-mønster verificeret: {pattern}")
    else:
        print("  ADVARSEL: intet URL-mønster gav 200 — bruger basis-mønster "
              "(verificér produkt-URLs manuelt før import!).")
        pattern = URL_PATTERNS[0]

    rows = []
    for h in hits:
        # field_product/title er ALLEREDE komplet produktnavn (verificeret i
        # navnegennemgang 2026-12-12) — præfikser IKKE producer (gav støj som
        # "1423 APS Patridom ..." og "A.H. Riise Spirits A.H. Riise ...").
        name = (h.get("title") or [{}])[0].get("value") if h.get("title") else None
        name = name or h.get("field_product")
        pricings = ((h.get("price_table") or {}).get("pricings") or [])
        price = pricings[0].get("inc") if pricings else None
        image = h.get("product_image_large") or h.get("product_image_thumb")
        # Supervins API leverer relative Magento-stier (/media/catalog/...).
        # Sæt altid domæne foran, så image_url altid er absolut.
        if isinstance(image, str) and image.startswith("/"):
            image = "https://www.supervin.dk" + image
        rows.append({
            "name": (name or "").strip(),
            "url": pattern.format(base=BASE, node_path=h.get("node_path", "")),
            "price_dkk": to_float(str(price)) if price is not None else None,
            "in_stock": bool(h.get("commerce_stock_bool")),  # 1/0, aldrig NULL
            "volume_cl": to_volume_cl(h.get("content_label")),
            "abv": to_abv(str(h.get("alcohol")) + "%" if h.get("alcohol") else None),
            "image_url": image if isinstance(image, str) else None,
            "description": h.get("body_short") or None,
            "ean": to_ean(h.get("product_sku")),
        })
        time.sleep(0.05)

    rows = [r for r in rows if r["name"] and r["url"]]
    # multi-flaske-filteret kører inde i write_import_sql (centraliseret 2026-12-12)
    path = write_import_sql(
        "Supervin", "stg_supervin_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            "Algolia Products_dk, filter facet_types:Rom. Pris = price_table.pricings[0].inc. "
            "in_stock = commerce_stock_bool. EAN = product_sku. URL-mønster: " + pattern
        ),
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r.get("image_url"))
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")


if __name__ == "__main__":
    main()
