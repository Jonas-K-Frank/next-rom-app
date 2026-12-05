#!/usr/bin/env python3
"""Whiskyeksperten.dk scraper — reneste butik, ingen anti-bot.

Quirks (vidensbase):
- Katalog: /rom?p=1-9, 61 pr. side (~509 rom).
- Alt i produktkortene: h5.name, name_extra ("70 cl, 40%"),
  quantity / quantity warning ("På lager"/"Ikke på lager" — klassen hedder
  'quantity warning' for udsolgte), price, billede i <picture><img src/data-src>.
- Produktsider er JS-renderede uden beskrivelser -> description NULL.
- Side 10+ har et JS-template-spøgelse ('+e.link_rewrite+') -> filtrér væk.

Kør:  python3 scripts/scrape/whiskyeksperten.py
Output: scripts/import/whiskyeksperten_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    coerce_stock, dedupe_rows, is_product_url, to_float, to_volume_cl,
    to_abv, write_import_sql,
)

BASE = "https://whiskyeksperten.dk"
CATALOG = "https://whiskyeksperten.dk/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "whiskyeksperten_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def main() -> None:
    session = requests.Session()
    rows = []
    page = 1
    empty_pages = 0
    while page <= 12 and empty_pages < 2:
        html = get(f"{CATALOG}?p={page}", session)
        # produktkort
        cards = re.split(r'class="[^"]*\bproduct\b[^"]*"', html)[1:]
        found = 0
        for card in cards:
            m_name = re.search(r'<h5[^>]*class="[^"]*name[^"]*"[^>]*>\s*(?:<a[^>]*>)?\s*([^<]+?)\s*(?:</a>)?\s*</h5>', card)
            m_href = re.search(r'href="([^"]+)"', card)
            m_extra = re.search(r'class="[^"]*name_extra[^"]*"[^>]*>([^<]+)<', card)
            m_price = re.search(r'class="[^"]*price[^"]*"[^>]*>\s*([^<]+?)\s*<', card)
            m_stock = re.search(r'class="[^"]*quantity(?:\s+warning)?[^"]*"[^>]*>\s*([^<]+?)\s*<', card)
            m_img = re.search(r'<img[^>]+(?:data-src|src)="([^"]+)"', card)
            if not (m_name and m_href):
                continue
            url = m_href.group(1)
            if not url.startswith("http"):
                url = BASE + url
            # JS-template-spøgelse filtreres
            if "+e.link_rewrite+" in url or not is_product_url(url):
                continue
            name = m_name.group(1).strip()
            if not name or name.startswith("+"):
                continue
            extra = m_extra.group(1) if m_extra else ""
            vol = to_volume_cl(extra)
            abv = to_abv(extra)
            rows.append({
                "name": name,
                "url": url,
                "price_dkk": to_float(m_price.group(1)) if m_price else None,
                "in_stock": coerce_stock(m_stock.group(1)) if m_stock else False,
                "volume_cl": vol,
                "abv": abv,
                "image_url": m_img.group(1) if m_img else None,
                "description": None,  # JS-renderede produktsider
            })
            found += 1
        print(f"  Side {page}: {found} produkter")
        empty_pages = empty_pages + 1 if found == 0 else 0
        page += 1
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    path = write_import_sql(
        "Whiskyeksperten", "stg_whiskyeksperten_dk", "https://whiskyeksperten.dk",
        rows, str(OUT),
    )
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {sum(1 for r in rows if r['volume_cl'] is None)}, "
          f"uden ABV: {sum(1 for r in rows if r['abv'] is None)}")


if __name__ == "__main__":
    main()
