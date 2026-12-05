#!/usr/bin/env python3
"""Whisky.dk scraper — DanDomain Webshop.

Quirks (2026-12, udledt fra levende HTML):
- Katalog: /shop/rom-4sN.html (N=1..), produkter ender på -<id>p.html.
- Produktsider:
  - navn: <h1><SPAN CLASS="Description_Productinfo" itemprop="name">…</SPAN></h1>
  - pris: <span content="399.00" itemprop="price" …> (content-attribut = decimal-punktum)
  - lager: icon-in-stock.png / "På lager" (ellers FALSE)
  - billede: første <meta property="og:image" content="…">
  - volumen/ABV: parses fra PRODUKTSIDENS h1-navn (IKKE thumbnail-tekst på
    katalogsiden — den viste 50 i stedet for 700 ml)
  - beskrivelse: itemprop="description"-blokken, HTML-tags fjernes
- URL-filter: /opskrift/ og /cocktail/ via common.is_product_url (Mojito-fælden).

Kør:  python3 scripts/scrape/whiskydk.py
Output: scripts/import/whisky_dk_import.sql
"""

import html as htmllib
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    coerce_stock, dedupe_rows, is_product_url, to_abv, to_float,
    to_volume_cl, write_import_sql,
)

BASE = "https://www.whisky.dk"
CATALOG = "https://www.whisky.dk/shop/rom-4s{page}.html"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "whisky_dk_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def catalog_urls(session: requests.Session) -> list[str]:
    urls: list[str] = []
    for page in range(1, 80):
        try:
            html = get(CATALOG.format(page=page), session)
        except requests.HTTPError as e:
            if e.response is not None and e.response.status_code == 404:
                break
            raise
        links = re.findall(r'href="(/shop/[^"]+-\d+p\.html)"', html)
        new = []
        for u in links:
            full = BASE + u
            if full in urls or full in new:
                continue
            if not is_product_url(full):
                continue
            new.append(full)
        urls.extend(new)
        print(f"  Katalogside {page}: {len(new)} nye produkter")
        if not new:
            break
        time.sleep(0.4)
    return urls


def parse_product(url: str, session: requests.Session) -> dict | None:
    html = get(url, session)
    # navn sidder i h1's itemprop="name" (IKKE vilkårlig itemprop="name",
    # som også findes i breadcrumbs og giver "Rom")
    m_name = re.search(r'<h1[^>]*>.*?itemprop="name"[^>]*>([^<]+)<', html, re.S)
    if not m_name:
        m_name = re.search(r"<h1[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*<", html, re.S)
    if not m_name:
        return None
    name = htmllib.unescape(m_name.group(1)).strip()

    m_price = re.search(r'content="([\d.,]+)"\s+itemprop="price"', html)
    if not m_price:
        m_price = re.search(r'itemprop="price"[^>]*content="([\d.,]+)"', html)
    price = to_float(m_price.group(1)) if m_price else None

    in_stock = bool(re.search(r'icon-in-stock\.png', html)) or coerce_stock(
        re.search(r'(På lager[^<]*|Ikke på lager[^<]*|Udsolgt[^<]*)', html).group(1)
    ) if re.search(r'(På lager|Ikke på lager|Udsolgt)', html) else False

    m_img = re.search(r'<meta\s+property="og:image"\s+content="([^"]+)"', html)

    m_desc = re.search(r'itemprop="description"[^>]*>(.*?)</div>\s*<', html, re.S)
    desc = None
    if m_desc:
        desc = re.sub(r"<[^>]+>", " ", m_desc.group(1))
        desc = htmllib.unescape(re.sub(r"\s+", " ", desc)).strip() or None

    return {
        "name": name,
        "url": url,
        "price_dkk": price,
        "in_stock": bool(in_stock),
        "volume_cl": to_volume_cl(name),
        "abv": to_abv(name),
        "image_url": m_img.group(1) if m_img else None,
        "description": desc,
    }


def main() -> None:
    session = requests.Session()
    urls = catalog_urls(session)
    print(f"Fundet {len(urls)} produkt-URLer — henter produktsider…")
    rows = []
    for i, url in enumerate(urls, 1):
        try:
            row = parse_product(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue
        if row:
            rows.append(row)
        if i % 25 == 0:
            print(f"  {i}/{len(urls)}")
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    write_import_sql(
        "Whisky.dk", "stg_whisky_dk", BASE,
        rows, str(OUT),
        extra_notes=f"Volumen/ABV fra produktsidens h1 (ikke thumbnail). Uden volumen: {n_vol}, uden ABV: {n_abv}.",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}")


if __name__ == "__main__":
    main()
