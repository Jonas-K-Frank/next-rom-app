#!/usr/bin/env python3
"""Gila Vin (gilavin.dk) scraper — WooCommerce/Elementor (Etape 3, butik 26).

Rekognosceret 2026-12-19 mod rå HTML (recon/etape3/gilavin_rom_p*.html,
21 rom i 'Rom/Spiritus'-kategorien: 16 på side 1 + 5 på side 2):
- Kategoriside: /vare-kategori/rom/ + /vare-kategori/rom/page/2/ osv.
  Underkategorien 'Danmark' er en DELMÆNGDE (A.H. Riise + DGR + MEZ Clado
  + Knaplund-GIN-krydssalg) — SCRAPES IKKE. Knaplund-gin står også i
  underkategorien; hovedkategorien er ren rom (verificeret i navne-quiz).
- Kort-struktur: <li class="product type-product post-XXX status-publish
  instock|outofstock ..."> — LAGERSTATUS står i li-klassen (eksplicit,
  ikke page-wide tekst-match à la Magento-ordbogs-fælden).
- Pris: 'woocommerce-Price-amount amount'><bdi><span class="woocommerce-
  Price-currencySymbol">kr.</span>375.00</bdi> — beløb EFTER valuta-span
  (LG Whisky-mønsteret; to_float håndterer punktum-decimal).
- Billeder er LAZY-LOADEDE: src er et data:image/svg+xml-PLACEHOLDER;
  den rigtige URL står i data-lazy-src (fallback: noscript/src).
  Domæne: gilavin.dk/wp-content/... — NYT billededomæne, SKAL tilføjes
  remotePatterns i next.config.ts (kræver commit+push+deploy).
- 'Se pris ved 6 flasker' er en onsale-badge — IGNORERES (stregpris-reglen).
- PDP: Yoast Product-JSON-LD (name, description, image, sku, offers →
  UnitPriceSpecification.price). Beskrivelser er TYNDere ('A.H. Riise Rom.')
  — volumen/ABV parses KUN fra titel + PDP-beskrivelse, ALDRIG fra den
  rå side (CSS bredde-procenter = falsk ABV-fælde!).

Kør:  python3.11 scripts/scrape/gilavin.py   (NB: kræver Python 3.10+)
Output: scripts/import/gilavin_import.sql
"""

import html as html_mod
import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, to_float, to_abv, to_ean, to_volume_cl, write_import_sql

BASE = "https://gilavin.dk"
CATEGORY = f"{BASE}/vare-kategori/rom/"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "gilavin_import.sql"


TITLE_RE = re.compile(r'<h2 class="woocommerce-loop-product__title">(.*?)</h2>', re.S | re.I)
LINK_RE = re.compile(r'href="([^"]+)"\s+class="woocommerce-LoopProduct-link', re.I)
PRICE_RE = re.compile(r'woocommerce-Price-currencySymbol[^>]*>kr\.</span>\s*([\d.,]+)</bdi>', re.I)
LAZY_IMG_RE = re.compile(r'data-lazy-src="([^"]+)"', re.I)
IMG_RE = re.compile(r'<noscript><img[^>]*src="([^"]+)"', re.I)
# Tredje fald: nogle kort er IKKE lazy-loadede — rigtig URL direkte i src
# (A.H. Riise/Old St. Croix-kortene 2026-12-19). src må ikke være data:-placeholder.
SRC_IMG_RE = re.compile(r'<img[^>]*\ssrc="([^"]+)"', re.I)
OG_DESC_RE = re.compile(r'<meta property="og:description" content="([^"]*)"', re.I)
JSONLD_DESC_RE = re.compile(r'"@type":"Product".*?"description":"(.*?)"', re.S)
# 2026-12-29: Yoast Product-JSON-LD kan også have "sku" (ofte = EAN).
# to_ean() filtrerer alt der ikke er 8-14 cifre (interne varenumre osv.).
JSONLD_SKU_RE = re.compile(r'"@type":"Product".*?"sku":"((?:[^"\\]|\\.)*)"', re.S)


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"</(p|div|tr|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def pdp_enrich(session: requests.Session, url: str) -> tuple[str | None, float | None, float | None, str | None]:
    """Hent PDP: description-kilde (JSON-LD/og:description) + volumen/ABV.
    ABV/volumen scannes KUN i beskrivelse + titel — aldrig i rå HTML
    (CSS-bredde-procenter ville give falske ABV'er)."""
    try:
        r = session.get(url, headers=HEADERS, timeout=30)
        r.raise_for_status()
    except requests.RequestException as e:
        print(f"  ! PDP-fejl {url}: {e}")
        return None, None, None, None
    page = r.text
    desc = None
    m = OG_DESC_RE.search(page)
    if m:
        desc = html_mod.unescape(m.group(1))
    m = JSONLD_DESC_RE.search(page)
    if m:
        cand = json.loads('"' + m.group(1).replace('\\"', '"') + '"') if m.group(1) else None
        if not desc or (cand and len(cand) > len(desc)):
            desc = cand
    # Volumen/ABV fra beskrivelse (JSON-LD er URL-escaped \\/, rens det)
    text = (desc or "").replace("\\/", "/")
    title_m = re.search(r'<h1[^>]*>(.*?)</h1>', page, re.S | re.I)
    title_text = strip_tags(title_m.group(1)) if title_m else ""
    volume_cl = to_volume_cl(title_text) or to_volume_cl(text or None)
    abv = to_abv(title_text) or to_abv(text or None)
    # EAN fra Yoast JSON-LD "sku" (renset; None hvis fraværende/ikke-stregkode)
    m = JSONLD_SKU_RE.search(page)
    ean = to_ean(html_mod.unescape(m.group(1).replace("\\/", "/"))) if m else None
    return (clean_description(desc) if desc else None), volume_cl, abv, ean


def main() -> None:
    session = requests.Session()
    rows = []
    seen_urls: set[str] = set()
    page = 1
    while True:
        url = CATEGORY if page == 1 else f"{CATEGORY}page/{page}/"
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            # WooCommerce giver 404 (ikke tom liste) efter sidste side.
            print(f"  side {page}: 404 = katalog-slut, stopper")
            break
        r.raise_for_status()
        # Kort-start-matches: li-klassen (med instock/outofstock) står i
        # selve match-teksten — den må IKKE splittes væk (derfor finditer,
        # ikke split).
        starts = list(re.finditer(r'<li class="product type-product[^"]*">', r.text, re.I))
        parsed_on_page = 0
        for i, m in enumerate(starts):
            stock_class = m.group(0)
            block = r.text[m.end(): starts[i + 1].start() if i + 1 < len(starts) else len(r.text)]
            block = block.split("</li>")[0]
            mt = TITLE_RE.search(block)
            ml = LINK_RE.search(block)
            mp = PRICE_RE.search(block)
            if not (mt and ml and mp):
                continue
            title = strip_tags(mt.group(1))
            product_url = ml.group(1)
            if product_url in seen_urls:
                continue
            in_stock = "outofstock" not in stock_class and "instock" in stock_class
            price = to_float(mp.group(1))
            img = None
            mi = LAZY_IMG_RE.search(block)
            if mi and not mi.group(1).startswith("data:"):
                img = mi.group(1)
            if not img:
                mi = IMG_RE.search(block)
                if mi:
                    img = mi.group(1)
            if not img:
                mi = SRC_IMG_RE.search(block)
                if mi and not mi.group(1).startswith("data:"):
                    img = mi.group(1)
            seen_urls.add(product_url)
            # Titel-først volumen/ABV (kendt mønster), PDP beriger resten
            volume_cl = to_volume_cl(title)
            abv = to_abv(title)
            desc, pdp_vol, pdp_abv, pdp_ean = pdp_enrich(session, product_url)
            if volume_cl is None:
                volume_cl = pdp_vol
            if abv is None:
                abv = pdp_abv
            rows.append({
                "name": title,
                "url": product_url,
                "price_dkk": price,
                "in_stock": in_stock,
                "volume_cl": volume_cl,
                "abv": abv,
                "image_url": img,
                "description": desc,
                "ean": pdp_ean,
            })
            parsed_on_page += 1
            time.sleep(0.4)
        print(f"  side {page}: {parsed_on_page} produkter")
        if parsed_on_page == 0:
            break
        page += 1
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Gila Vin", "stg_gilavin_dk", BASE,
        rows, str(OUT),
        extra_notes="WooCommerce/Elementor. Lagerstatus fra li-klasse (instock/outofstock). "
                    "Billeder: gilavin.dk/wp-content (NYT domæne — tilføj remotePatterns ved deploy). "
                    "Beskrivelser fra PDP JSON-LD/og:description (tynde — pipeline-kilder, ikke færdigtekster). "
                    "'Danmark'-underkategorien er en delmængde og scrapes ikke.",
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")
        print("  Navne-quiz (til krydssalgskontrol — LÆS ALLE):")
        for r in rows:
            print(f"    {r['name']}")
    print("\n  HUSK: gilavin.dk skal i remotePatterns (next.config.ts) før deploy.")


if __name__ == "__main__":
    main()
