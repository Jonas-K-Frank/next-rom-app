#!/usr/bin/env python3
"""Havnens Vin (havnens-vin.dk) scraper — Magento katalog.

Quirks (recon 2026-12-12, scripts/import/recon/etape2/havnens_rom_p1.html):
- Kategori: https://havnens-vin.dk/spiritus/rom.html (MED .html!)
- ALLE ~59 produkter server-rendres på ÉN side (ingen pagination fundet).
- Hvert korts <a class="product-item-link"> bærer title-attribute med det
  FULDE navn inkl. ABV + volumen ("... dominikansk rom 40% 70 cl") —
  volumen/ABV udledes derfra.
- Pris i <span class="price">899,00 DKK</span> i samme kort-blok.
- Beskrivelse findes ikke i kataloget -> NULL (PDP-beskrivelser kan
  tilføjes i beskrivelses-pipelinen senere).
- Billeder på havnens-vin.dk/media/ -> TILFØJ i remotePatterns ved deploy.

Kør:  python3 scripts/scrape/havnens.py
Output: scripts/import/havnens_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://havnens-vin.dk"
CATALOG = "https://havnens-vin.dk/spiritus/rom.html"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "havnens_import.sql"


def main() -> None:
    session = requests.Session()
    print("Havnens Vin: henter katalog (én side)…")
    r = session.get(CATALOG, headers=HEADERS, timeout=30)
    r.raise_for_status()
    html = r.text

    # Kort-blokke: split på produkt-link-klassen; hver chunk indeholder
    # title- og href-attributter efter splitpunktet + kortets pris.
    chunks = html.split('class="product-item-link"')[1:]
    rows = []
    for chunk in chunks:
        head = chunk[:600]
        m_title = re.search(r'title="([^"]+)"', head)
        m_href = re.search(r'href="([^"]+)"', head)
        if not (m_title and m_href):
            continue
        name = m_title.group(1).strip()
        url = m_href.group(1)
        if not url.startswith("http"):
            url = BASE + url
        m_price = re.search(r'class="price">\s*([^<]+?)\s*<', chunk)
        # LAGER: brug KUN det eksplicitte stock-element — Magento har
        # "Out of stock" i JS-oversættelsesordbogen på ALLE sider
        # (teaser-fælde, fanget 2026-12-12: alle 56 blev udsolgte!).
        in_stock = 'class="stock unavailable"' not in chunk
        rows.append({
            "name": name,
            "url": url,
            "price_dkk": to_float(m_price.group(1)) if m_price else None,
            "in_stock": in_stock,
            "volume_cl": to_volume_cl(name),
            "abv": to_abv(name),
            "image_url": None,  # kataloget lazy-loads billeder; PDP senere
            "description": None,
        })

    # PDP-berigelse: katalog-titlerne er BLANDEDÉ — nogle er rene navne,
    # andre SEO-beskrivelser ("...med eksotisk etiket fra Havnens Vin").
    # Hent derfor hver produktside for ren h1 + og:image + meta-beskrivelse
    # (kun ~55 sider). Volumen/ABV beholdes fra katalog-titlen (h1 mangler
    # ofte ABV).
    print(f"  {len(rows)} rækker fra kataloget — beriger fra produktsider…")
    enriched = []
    for i, row in enumerate(rows, 1):
        try:
            pdp = session.get(row["url"], headers=HEADERS, timeout=30)
            pdp.raise_for_status()
            pdp_html = pdp.text
        except Exception as e:
            print(f"  ! {row['url']}: {e} — beholder katalog-data")
            enriched.append(row)
            continue
        # H1 kan indeholde vilkårlig nested markup — fang hele blokken
        # og strip tags bagefter (den gamle strikse regex missede 31
        # sider, hvorefter katalog-titlens SEO-beskrivelser med \n\n
        # og alt-tekst-blokke blev stående som produktnavne!).
        m_h1 = re.search(r"<h1[^>]*>(.*?)</h1>", pdp_html, re.DOTALL)
        if m_h1:
            h1_clean = re.sub(r"<[^>]+>", " ", m_h1.group(1))
            h1_clean = re.sub(r"\s+", " ", h1_clean).strip()
            if h1_clean:
                row["name"] = h1_clean
        # og:image: attributter kan have linjeskift imellem (Uhrskov-
        # fælden) — brug \s+ og tillad begge attr-ordener.
        m_img = re.search(
            r'<meta[^>]*property\s*=\s*"og:image"[^>]*content\s*=\s*"([^"]+)"', pdp_html
        ) or re.search(
            r'<meta[^>]*content\s*=\s*"([^"]+)"[^>]*property\s*=\s*"og:image"', pdp_html
        ) or re.search(
            r'<meta\s+property\s*=\s*"og:image"\s+content\s*=\s*"([^"]+)"', pdp_html, re.DOTALL
        )
        if m_img:
            row["image_url"] = m_img.group(1)
        m_desc = re.search(r'<meta[^>]*name="description"[^>]*content="([^"]*)"', pdp_html)
        if m_desc:
            row["description"] = m_desc.group(1)
        if re.search(r'class="stock unavailable"', pdp_html):
            row["in_stock"] = False
        enriched.append(row)
        if i % 10 == 0:
            print(f"  … {i}/{len(rows)}")
        time.sleep(0.3)
    rows = enriched

    path = write_import_sql(
        "Havnens Vin", "stg_havnens_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            "Magento katalog-side (én side, ingen pagination) + PDP-berigelse: "
            "ren h1 fra hver produktside (katalog-titler er blandede navne/"
            "SEO-beskrivelser), og:image, meta-beskrivelse, udsolgt-detektering. "
            "Volumen/ABV fra katalog-titel. Billeder på havnens-vin.dk/media/ -> "
            "remotePatterns ved deploy."
        ),
    )
    n_vol = sum(1 for r2 in rows if r2["volume_cl"] is None)
    n_abv = sum(1 for r2 in rows if r2["abv"] is None)
    n_price = sum(1 for r2 in rows if r2["price_dkk"] is None)
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden pris: {n_price}")
    if rows and n_price > len(rows) * 0.5:
        print("⚠️  ADVARSEL: Over halvdelen uden pris — tjek kort-parsning!")


if __name__ == "__main__":
    main()
