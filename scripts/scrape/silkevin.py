#!/usr/bin/env python3
"""Silkevin (silkevin.dk) scraper — SmartWeb via google_sitemap.

Samme tilgang som vinmedmere.py: sitemap -> produktsider -> parse.
Quirks (recon 2026-12-12, scripts/import/recon/etape2/):
- SmartWeb-sitemap på https://silkevin.dk/feeds/google_sitemap/.
- Rom ligger IKKE som egen kategori i sitemappet — rom-produkterne er
  registreret under /shop/18-spiritus/ (279 URLer blandt whisky m.m.).
- Derfor: hent ALLE spiritus-sider og filtrér på runtime-markør for rom
  (breadcrumb/link til /shop/51-rom/ findes på rom-produktsider).
- Produktside: h1 = navn, itemprop="price" i offers-blok (teaser-fælde:
  brug KUN offers-blokken!), meta description, og:image. SmartWeb viser
  ikke lagerstatus i server-HTML -> in_stock=TRUE antaget.

Kør:  python3 scripts/scrape/silkevin.py
Output: scripts/import/silkevin_import.sql
"""

import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://silkevin.dk"
SITEMAP = "https://silkevin.dk/feeds/google_sitemap/"
SPIRITUS_PATH = "/shop/18-spiritus/"

# DEFINITIV rom-liste: udtrukket fra browser-renderede kategorisider
# (Cmd+S af /shop/51-rom/ — katalog er Vue-renderet og usynligt for curl;
# hash-pagineringen #!?page=N sender aldrig side 2+ til serveren).
# Genopfrisk listen ved at gemme de renderede sider igen og køre:
#   cat silkevin_rom_p*_rendered*.html | grep -oE '<rom-URL-regex>' | sort -u
ROM_URLS_FILE = Path(__file__).resolve().parents[1] / "import" / "recon" / "etape2" / "silkevin" / "rom_urls.txt"

# Fallback-klassifikation til IKKE-listede URLer (nye produkter siden
# snapshot): markør i navn ELLER kendt rom-brand. Nyheder logges.
ROM_NAME = re.compile(
    r"\brum\b|\brom\b|\brhum\b|cachaca|cachaça|aguardiente|\bron\b", re.I,
)
ROM_BRANDS = re.compile(
    r"malteco|matusalem|flor de cana|diplomatic|dos maderas|santos dumont"
    r"|zafra|abuelo|millonario|plantation|planteray|malecon|esclavo"
    r"|cristobal|havana club|appleton|mount gay|doorly|el dorado"
    r"|pampero|pyrat|botran|zacapa|barcelo|brugal|pusser"
    r"|captain morgan|bacardi|kraken|relicario|rio chagres|la mauny"
    r"|london dock|lazy dodo|ekte |chairmans reserve", re.I,
)
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "silkevin_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def main() -> None:
    session = requests.Session()
    print("Silkevin: henter sitemap…")
    xml = get(SITEMAP, session)
    urls = [u for u in re.findall(r"<loc>\s*(https?://[^<]+?)\s*</loc>", xml)
            if SPIRITUS_PATH in u]
    print(f"  {len(urls)} spiritus-URLs fra sitemap — filtrerer rom ved hentning…")

    # Definitiv rom-liste fra renderede kategorisider:
    rom_urls = set()
    if ROM_URLS_FILE.exists():
        rom_urls = {u.strip() for u in ROM_URLS_FILE.read_text().splitlines() if u.strip()}
        print(f"  {len(rom_urls)} definitive rom-URLs fra rom_urls.txt")
    else:
        print("  ⚠️  rom_urls.txt mangler — klassificerer kun via navn (rækketallet bliver for lavt!)")

    rows = []
    for i, url in enumerate(urls, 1):
        try:
            page_html = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue
        m_name = re.search(r"<h1[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*(?:<[^>]+>\s*)*</h1>", page_html)
        if not m_name:
            continue
        name = m_name.group(1).strip()
        # Rom-klassifikation: markør i navn ELLER kendt rom-brand.
        # Rom-tjek: definitiv liste ELLER navne-klassifikation for nyheder.
        if url in rom_urls:
            pass  # bekræftet rom
        elif ROM_NAME.search(name) or ROM_BRANDS.search(name):
            print(f"  + NY rom (ikke i rom_urls.txt — opdater listen!): {name}")
        else:
            continue  # ikke-rom (gin, whisky osv.)
        m_offers = re.search(
            r'itemprop="priceCurrency"[^>]*>.*?itemprop="price"[^>]*content="([^"]+)"',
            page_html, re.S)
        if not m_offers:
            m_offers = re.search(
                r'itemprop="priceCurrency".{0,400}?itemprop="price".{0,20}?content="([^"]+)"',
                page_html, re.S)
        m_desc = re.search(r'<meta[^>]*name="description"[^>]*content="([^"]*)"', page_html)
        m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', page_html)
        # SmartWeb-specs som fallback for volumen/ABV:
        spec_vol = re.search(r"(?:Indhold|Volumen|Størrelse)[^0-9]*([0-9,.]+)\s*(cl|ml)", page_html, re.I)
        spec_abv = re.search(r"(?:Alkohol|ABV)[^0-9]*([0-9,.]+)\s*%", page_html, re.I)
        vol = to_volume_cl(name) or (
            to_volume_cl(f"{spec_vol.group(1)} {spec_vol.group(2)}") if spec_vol else None)
        abv = to_abv(name) or (to_abv(spec_abv.group(1) + "%") if spec_abv else None)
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
        if i % 25 == 0:
            print(f"  … {i}/{len(urls)} (fundet rom: {len(rows)})")
        time.sleep(0.4)

    path = write_import_sql(
        "Silkevin", "stg_silkevin_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            "SmartWeb sitemap -> /shop/18-spiritus/ sider -> rom-detekteret via "
            "/shop/51-rom/-markør på produktsiden. in_stock=TRUE antaget. "
            "PRIS-VALIDERING: ens priser = teaser-fælde — tjek antal forskellige."
        ),
    )
    n_vol = sum(1 for r2 in rows if r2["volume_cl"] is None)
    n_abv = sum(1 for r2 in rows if r2["abv"] is None)
    prices = {r2["price_dkk"] for r2 in rows if r2["price_dkk"]}
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, {len(prices)} forskellige priser")
    if rows and len(prices) <= 2:
        print("⚠️  ADVARSEL: Mistænkeligt få forskellige priser — tjek offers-blok-parsning!")


if __name__ == "__main__":
    main()
