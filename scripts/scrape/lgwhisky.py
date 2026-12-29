#!/usr/bin/env python3
"""LG Whisky (lgwhisky.dk) scraper — WooCommerce.

Quirks (recon 2026-12-12, scripts/import/recon/etape2/lgwhisky_*.html):
- Kategori: https://lgwhisky.dk/rom/ (i RODEN, ikke /produkt-kategori/!),
  pagineret som /rom/page/N/ (WooCommerce-standard).
- Kort-markup er ikke-standard (custom tema) -> URL'er matches på
  li.product-blokke / slug-format i roden, navn+pris+lager hentes fra
  HVER PRODUKTSIDE (som hos Østerbro Vin).
- Produktsider: h1 = fuldt navn inkl. ABV+volumen ("... 57,1% Watt Rum
  70 cl."), "På lager"-tekst for lagerstatus, pris i
  woocommerce-Price-amount (DKK-format med komma).
- NB: butikken hedder LG Whisky men er også rom-forhandler (kryds-salg
  filtreres centralt: 'single malt whisky').

Kør:  python3 scripts/scrape/lgwhisky.py
Output: scripts/import/lgwhisky_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import to_abv, to_float, to_ean, to_volume_cl, write_import_sql

BASE = "https://lgwhisky.dk"
CATALOG = "https://lgwhisky.dk/rom/"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
# Kendte ikke-produkt-stier der matcher slug-formatet:
SKIP_PREFIXES = ("arrangementer", "artikler", "om-", "handelsbetingelser",
                "kontakt", "faq", "blog", "kategori", "produkt-kategori",
                "shop", "cart", "checkout", "min-konto")
OUT = Path(__file__).resolve().parents[1] / "import" / "lgwhisky_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def product_urls_on_page(html_page: str) -> set[str]:
    """Find produkt-URLs: rod-slugs (verificeret 2026-12-12: 12 stk/side,
    hverken li.type-product eller produkt_title er i server-HTML'en —
    kortene lazy-loades, men slug-linkene ER der)."""
    urls = set()
    for a in re.finditer(r'href="(https://lgwhisky\.dk/[a-z0-9-]{20,}/)"', html_page):
        slug = a.group(1).rstrip("/").rsplit("/", 1)[-1]
        if slug and not slug.startswith(SKIP_PREFIXES):
            urls.add(a.group(1))
    return urls


def main() -> None:
    session = requests.Session()
    print("LG Whisky: henter katalogsider…")
    all_urls: set[str] = set()
    page = 1
    while True:
        url = CATALOG if page == 1 else f"{CATALOG}page/{page}/"
        try:
            html_page = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            break
        new = product_urls_on_page(html_page)
        print(f"  Side {page}: {len(new)} produkter")
        if not new or new <= all_urls:
            break
        all_urls |= new
        page += 1
        if page > 20:
            break
        time.sleep(0.4)

    print(f"  I alt {len(all_urls)} produkt-URLs — henter produktsider…")
    rows = []
    for i, purl in enumerate(sorted(all_urls), 1):
        try:
            page_html = get(purl, session)
        except Exception as e:
            print(f"  ! {purl}: {e}")
            continue
        m_name = re.search(r'<h1[^>]*class="[^"]*product_title[^"]*"[^>]*>([^<]+)', page_html)
        if not m_name:
            continue
        name = m_name.group(1).strip()
        # Pris (v3): Price-amount-blokken strippes for tags, første taltrin
        # = beløbet. Formater set i recon (2026-12-12):
        #   'Price-amount amount"><span ...>kr.</span>620.00</span></span>'
        #   '<bdi><span ...>kr.</span>1,170.00</bdi></span>'
        price = None
        idx = page_html.find('woocommerce-Price-amount amount">')
        if idx != -1:
            seg = re.sub(r"<[^>]+>", " ", page_html[idx:idx + 400])
            m_num = re.search(r"[0-9][0-9.,]*", seg)
            if m_num:
                raw = m_num.group(0)
                if "," in raw and "." in raw:
                    raw = raw.replace(",", "")  # tusindkomma: 1,170.00
                elif "," in raw and re.search(r",\d{2}$", raw):
                    raw = raw.replace(",", ".")  # decimal-komma
                price = to_float(raw)
        in_stock = bool(re.search(r"[Pp]å lager", page_html)) or \
            not re.search(r"udsolgt|Udsolgt", page_html)
        # 2026-12-29: EAN-forsøg via JSON-LD/attributter ("sku"/gtin). to_ean()
        # filtrerer alt der ikke er 8-14 cifre — intet fundet = None.
        m_ean = re.search(r'"sku"\s*:\s*"((?:[^"\\]|\\.)*)"', page_html) or \
            re.search(r'"gtin(?:13|8)?"\s*:\s*"([0-9]+)"', page_html)
        m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', page_html)
        m_desc = re.search(r'<meta[^>]*name="description"[^>]*content="([^"]*)"', page_html)
        if not m_desc:
            m_desc = re.search(r'<meta[^>]*property="og:description"[^>]*content="([^"]*)"', page_html)
        rows.append({
            "name": name,
            "url": purl,
            "price_dkk": price,
            "in_stock": in_stock,
            "volume_cl": to_volume_cl(name),
            "abv": to_abv(name),
            "image_url": m_img.group(1) if m_img else None,
            "description": m_desc.group(1) if m_desc else None,
            "ean": to_ean(m_ean.group(1)) if m_ean else None,
        })
        if i % 10 == 0:
            print(f"  … {i}/{len(all_urls)}")
        time.sleep(0.4)

    path = write_import_sql(
        "LG Whisky", "stg_lgwhisky_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            "WooCommerce: URLer fra /rom/ (rod-slug), data fra hver produktside. "
            "in_stock fra 'På lager'-tekst (udsolgt-text => False). "
            "NB: butikken fører også whisky — filtreres centralt."
        ),
    )
    n_vol = sum(1 for r2 in rows if r2["volume_cl"] is None)
    n_abv = sum(1 for r2 in rows if r2["abv"] is None)
    n_price = sum(1 for r2 in rows if r2["price_dkk"] is None)
    prices = {r2["price_dkk"] for r2 in rows if r2["price_dkk"]}
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden pris: {n_price}, "
          f"{len(prices)} forskellige priser")
    if rows and len(prices) <= 2:
        print("⚠️  ADVARSEL: Mistænkeligt få forskellige priser — tjek pris-parsning!")


if __name__ == "__main__":
    main()
