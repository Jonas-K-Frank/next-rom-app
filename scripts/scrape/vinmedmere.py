#!/usr/bin/env python3
"""Vinmedmere.dk scraper — SmartWeb/Angular, katalog er client-renderet.

Quirks (vidensbase):
- Brug robots.txt -> https://vinmedmere.dk/feeds/google_sitemap/
  -> filtrér /shop/295-... (25 rom).
- Produktsider er server-renderede i cp1252 (windows-1252)!
- Rigtig pris: itemprop="priceCurrency" ... itemprop="price" content= i
  OFFERS-blokken — DE FØRSTE itemprop="price" tilhører en "Årets Julerom"-teaser!
- Navne fra <h1> (bedre end <title>). Beskrivelse fra meta description.

Kør:  python3 scripts/scrape/vinmedmere.py
Output: scripts/import/vinmedmere_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import dedupe_rows, is_product_url, to_float, to_volume_cl, to_abv, write_import_sql

BASE = "https://vinmedmere.dk"
SITEMAP = "https://vinmedmere.dk/feeds/google_sitemap/"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "vinmedmere_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    # cp1252-kodet indhold!
    return r.content.decode("windows-1252", errors="replace")


def product_urls_from_sitemap(session: requests.Session) -> list[str]:
    xml = get(SITEMAP, session)
    urls = re.findall(r"<loc>\s*(https?://[^<]+?)\s*</loc>", xml)
    return [u for u in urls if "/shop/295-" in u]


def main() -> None:
    session = requests.Session()
    urls = product_urls_from_sitemap(session)
    print(f"Sitemap: {len(urls)} kandidat-URLer (/shop/295-)")
    rows = []
    for url in urls:
        if not is_product_url(url):
            continue
        try:
            html = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue

        # Navn fra <h1>
        m_name = re.search(r"<h1[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*(?:<[^>]+>\s*)*</h1>", html)
        # PRIS: find offers-blokken og brUG itemprop="price" DERFRA (teaser-fælde!)
        m_offers = re.search(
            r'itemprop="priceCurrency"[^>]*>.*?itemprop="price"[^>]*content="([^"]+)"',
            html, re.S,
        )
        if not m_offers:
            # bredere: content= kan stå før itemprop
            m_offers = re.search(
                r'itemprop="priceCurrency".{0,400}?itemprop="price".{0,20}?content="([^"]+)"',
                html, re.S,
            )
        # Beskrivelse fra meta description
        m_desc = re.search(r'<meta[^>]*name="description"[^>]*content="([^"]*)"', html)
        m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html)
        name = m_name.group(1).strip() if m_name else None
        if not name:
            continue
        vol = to_volume_cl(name)
        abv = to_abv(name)
        rows.append({
            "name": name,
            "url": url,
            "price_dkk": to_float(m_offers.group(1)) if m_offers else None,
            "in_stock": True,  # SmartWeb viser ikke lagerstatus i server-HTML
            "volume_cl": vol,
            "abv": abv,
            "image_url": m_img.group(1) if m_img else None,
            "description": m_desc.group(1) if m_desc else None,
        })
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    prices = [r["price_dkk"] for r in rows if r["price_dkk"]]
    same_price = len(set(prices)) <= 2 if prices else True
    write_import_sql(
        "Vin Med Mere", "stg_vinmedmere_dk", "https://vinmedmere.dk",
        rows, str(OUT),
        extra_notes=(
            "PRIS-VALIDERING: alle priser ens = mistrådig (teaser-fælde). "
            f"Prisvariation OK: {len(set(prices))} forskellige priser. "
            "in_stock=TRUE antaget (ingen lagerstatus i server-HTML)."
        ),
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    if same_price:
        print("⚠️  ADVARSEL: Mistænkeligt få forskellige priser — tjek offers-blok-parsning!")


if __name__ == "__main__":
    main()
