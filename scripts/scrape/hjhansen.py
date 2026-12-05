#!/usr/bin/env python3
"""HJ Hansen Vin (hjhansen-vin.dk) scraper — React/styled-components SSR.

Quirks (vidensbase):
- Katalog: /spiritus/rom?page=1-2 (~51 rom).
- Kort: ItemHeadline (navn), ItemSubtitle (brand -> KOMBINER med navn),
  ItemPrice ("329,95"), ItemStock ("På lager online"/"Kun X på lager online"/
  "Forudbestil" -> False), link ItemLink.
- Billede: <img src=... class="styles__ItemImage..."> — src står FØR klassen.
  (Tidligere fejl: 41 billeder manglede, rettet med hjh_images_fix.sql.)
- Volume/ABV sjældent oplyst -> NULL hvis ikke fundet i navn/undertekst.

Kør:  python3 scripts/scrape/hjhansen.py
Output: scripts/import/hjhansen_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    coerce_stock, dedupe_rows, is_product_url, to_float, to_abv,
    to_volume_cl, write_import_sql,
)

BASE = "https://www.hjhansen-vin.dk"
CATALOG = "https://www.hjhansen-vin.dk/spiritus/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "hjhansen_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def main() -> None:
    session = requests.Session()
    rows = []
    for page in (1, 2, 3, 4, 5):
        html = get(f"{CATALOG}?page={page}", session)
        # 2026-12: kortet er splittet i flere styles__-segmenter, så segmenter
        # efter 'class="styles__' virker ikke. Brug i stedet ItemLink-ankre som
        # kort-markører; resten af kortet (pris, lager) ligger frem til næste
        # anchor, og billedet ligger lige FØR anchoret.
        anchors = list(re.finditer(r'<a[^>]*class="[^"]*ItemLink[^"]*"[^>]*href="([^"]+)"', html))
        if not anchors:
            anchors = list(re.finditer(r'<a[^>]*href="([^"]+)"[^>]*class="[^"]*ItemLink', html))
        found = 0
        for idx, m_link in enumerate(anchors):
            start = m_link.start()
            end = anchors[idx + 1].start() if idx + 1 < len(anchors) else len(html)
            prev = anchors[idx - 1].start() if idx > 0 else 0
            card = html[start:end]
            head = html[prev:start]  # billed-beholder ligger før linket
            m_name = re.search(r'ItemHeadline[^"]*"[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*<', card)
            m_sub = re.search(r'ItemSubtitle[^"]*"[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*<', card)
            m_price = re.search(r'ItemPrice[^"]*"[^>]*>\s*([\d.,]+)', card)
            m_stock = re.search(r'ItemStock[^"]*"[^>]*>\s*([^<]+?)\s*<', card)
            # Billede: src FØR class (styles__ItemImage)
            m_img = re.search(r'<img[^>]+src="([^"]+)"[^>]*class="[^"]*ItemImage', head)
            if not m_img:
                m_img = re.search(r'<img[^>]+src="([^"]+)"', head)
            if not m_name:
                continue
            url = m_link.group(1)
            if not url.startswith("http"):
                url = BASE + url
            if not is_product_url(url):
                continue
            name = m_name.group(1).strip()
            brand = m_sub.group(1).strip() if m_sub else ""
            full_name = f"{name} {brand}".strip() if brand and brand.lower() not in name.lower() else name
            text_pool = f"{full_name} {brand}"
            rows.append({
                "name": full_name,
                "url": url,
                "price_dkk": to_float(m_price.group(1)) if m_price else None,
                "in_stock": coerce_stock(m_stock.group(1)) if m_stock else False,
                "volume_cl": to_volume_cl(text_pool),
                "abv": to_abv(text_pool),
                "image_url": m_img.group(1) if m_img else None,
                "description": None,  # SSR-kort har ingen beskrivelse
            })
            found += 1
        print(f"  Side {page}: {found} produkter")
        if found == 0:
            break

    rows = dedupe_rows(rows)
    n_img = sum(1 for r in rows if r["image_url"])
    write_import_sql(
        "HJ Hansen Vin", "stg_hjhansen_vin_dk", "https://www.hjhansen-vin.dk",
        rows, str(OUT),
        extra_notes=f"Billeder fundet: {n_img}/{len(rows)}. Hvis billeder mangler, tjek at src står FØR class (kendt fælde) og kør en hjh_images_fix-agtig UPDATE matchet på product_url.",
    )
    print(f"\nFærdig: {len(rows)} rækker ({n_img} med billede) -> {OUT}")


if __name__ == "__main__":
    main()
