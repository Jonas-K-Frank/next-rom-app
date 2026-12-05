#!/usr/bin/env python3
"""Juuls Vine (juuls.dk) scraper — Dynamicweb, ingen anti-bot.

Quirks (vidensbase):
- Katalog: https://www.juuls.dk/rom (PID=12731), ?PageNum=N, 9 pr. side (~47 sider).
- Pris/navn/varenummer i data-product-*-attributter på produktkortene.
- Volumen+ABV i spiritinfo ("70cl · 40% vol") på PRODUKTSIDEN.
- Beskrivelse i <h2>Beskrivelse</h2> på produktsiden (\n -> mellemrum via common).
- Lagerstatus: "På lager online"/"Få på lager online"/"Udsolgt online"/"Ukendt
  tilgængelighed" (ukendt -> FALSE, aldrig NULL).
- ECO Pouch = 2,8 L, Magnums = 1,5 L, BiB = 3 L (juuls_volume_fix).
- URL-filter /opskrift/, /cocktail/.

Kør:  python3 scripts/scrape/juuls.py
Output: scripts/import/juuls_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    coerce_stock, dedupe_rows, is_product_url, juuls_volume_fix,
    to_abv, to_float, to_volume_cl, write_import_sql,
)

BASE = "https://www.juuls.dk"
CATALOG = "https://www.juuls.dk/rom"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "juuls_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def catalog_pages(session: requests.Session) -> list[dict]:
    """Find produkter på katalogsiderne via data-product-*-attributter."""
    rows = []
    page = 1
    seen_pages = 0
    while True:
        html = get(f"{CATALOG}?PageNum={page}", session)
        found = 0
        # Dynamicweb: data-product-url er væk; hvert kort findes via
        # data-product-name, og URL'en ligger i første <a href> efter kortets
        # starttag (inden for samme produkt-blok).
        for m_name in re.finditer(r'data-product-name="([^"]*)"', html):
            tag_end = html.find(">", m_name.start())
            if tag_end == -1:
                continue
            attrs = html[m_name.start():tag_end]
            card = html[tag_end:tag_end + 4000]
            m_url = re.search(r'data-product-url="([^"]*)"', attrs)
            if not m_url:
                m_url = re.search(r'<a[^>]*href="([^"]+)"', card)
            m_price = re.search(r'data-product-price="([^"]*)"', attrs)
            m_num = re.search(r'data-product-number="([^"]*)"', attrs)
            if not m_url:
                continue
            url = m_url.group(1)
            if not url.startswith("http"):
                url = BASE + url
            if not is_product_url(url):
                continue
            rows.append({
                "name": m_name.group(1).strip(),
                "url": url,
                "price_dkk": to_float(m_price.group(1)) if m_price else None,
                "in_stock": True,  # præciseres på produktsiden
                "volume_cl": None,
                "abv": None,
                "image_url": None,
                "description": None,
                "_number": m_num.group(1) if m_num else None,
            })
            found += 1
        print(f"  Katalogside {page}: {found} produkter")
        if found == 0:
            break
        seen_pages += 1
        if seen_pages >= 60:  # sikkerhedsstop
            break
        page += 1
        time.sleep(0.5)
    return rows


def enrich_product(row: dict, session: requests.Session) -> dict:
    """Hent volumen/ABV/beskrivelse/lager/billede fra produktsiden."""
    url = row["url"]
    try:
        html = get(url, session)
    except Exception as e:
        print(f"  ! Kunne ikke hente {url}: {e}")
        return row

    # spiritinfo: nyt layout har topinfo-badges lige efter <h1 class="e-product-name">:
    #   <div class="d-flex juuls-topinfo">70CL</div><div class="d-flex juuls-topinfo">40 <span> %</span></div>
    infos = re.findall(r'juuls-topinfo">([^<]*)<', html)
    # Badges kan være [år, volumen, abv] eller [volumen, abv] — find volumen
    # på "cl"-mønsteret og tag næste numeriske badge som ABV.
    vol_idx = next((i for i, t in enumerate(infos) if re.search(r"\d+\s*cl", t, re.I)), None)
    if vol_idx is not None:
        row["volume_cl"] = to_volume_cl(infos[vol_idx])
        for t in infos[vol_idx + 1:]:
            m_abv = re.search(r"(\d+(?:[.,]\d+)?)", t)
            if m_abv:
                row["abv"] = float(m_abv.group(1).replace(",", "."))
                break
    else:
        # fallback: gammel "70cl · 40% vol"-tekst
        m = re.search(r'(\d+(?:[.,]\d+)?)\s*cl[^<]{0,20}?(\d+(?:[.,]\d+)?)\s*%', html)
        if m:
            row["volume_cl"] = to_volume_cl(m.group(1) + "cl")
            row["abv"] = to_abv(m.group(2) + "%")
    # ECO Pouch/Magnum/BiB-særltilfælde
    row["volume_cl"] = juuls_volume_fix(row["name"], row["volume_cl"])

    # beskrivelse efter <h2>Beskrivelse</h2>
    m = re.search(r'<h2[^>]*>\s*Beskrivelse\s*</h2>(.*?)(?:<h2|<footer|</article|</section)', html, re.S | re.I)
    if m:
        desc = re.sub(r"<[^>]+>", " ", m.group(1))
        row["description"] = desc

    # lagerstatus
    m = re.search(r'(På lager online|Få på lager online|Udsolgt online|Ukendt tilgængelighed)', html)
    if m:
        row["in_stock"] = coerce_stock(m.group(1))

    # billede (getimage.ashx-pattern fra tidligere runder)
    m = re.search(r'(?:src|content)="(https?://www\.juuls\.dk/admin/public/getimage\.ashx[^"]+)"', html)
    if m:
        row["image_url"] = m.group(1)
    else:
        m = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html)
        if m:
            row["image_url"] = m.group(1)
    return row


def main() -> None:
    session = requests.Session()
    print("Juuls Vine: henter katalog…")
    rows = catalog_pages(session)
    print(f"Fundet {len(rows)} produkter — henter produktsider…")
    for i, row in enumerate(rows, 1):
        rows[i - 1] = enrich_product(row, session)
        if i % 25 == 0:
            print(f"  {i}/{len(rows)}")
        time.sleep(0.3)
    rows = dedupe_rows(rows)
    path = write_import_sql(
        "Juuls Vine", "stg_juuls_dk", "https://www.juuls.dk",
        rows, str(OUT),
        extra_notes="Beskrivelser: \\n erstattet med mellemrum. URL-filter /opskrift/, /cocktail/ aktiv.",
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}")


if __name__ == "__main__":
    main()
