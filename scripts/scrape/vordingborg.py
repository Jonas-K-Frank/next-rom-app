#!/usr/bin/env python3
"""Vordingborg Vinhandel (vordingborgvinhandel.dk) scraper — WordPress/WooCommerce
med JetEngine JetWooBuilder-templates (Etape 3, butik 28).

REKognosceret 2026-12-20 mod recon/etape3/vordingborg_rom_p1.html
(~58 rom fordelt på 4 sider à 16 kort; pagination /page/2-4/):

- Kategori: /vare-kategori/spiritus/rom/ — NB ikke-/rom/ i roden.
- Kort: <li class="jet-woo-builder-product ... product type-product post-XXX
  status-publish (in|outof)stock ..."> — lagerstatus i li-klassen (som Gila).
  NB: kort-INDRETS er en hel Elementor-template med CSS — regex skal være
  præcis (se TITLE_RE/PRICE_RE), og volumen/ABV scannes ALDRIG page-wide.
- Titel: <h5 class="jet-woo-builder-archive-product-title"><a href="URL">NAVN</a>
- Pris-FÆLDE 1: tilbud har <del>originalpris</del> + <ins>udsalgspris</ins> —
  vi tager <ins>-beløbet (den reelle pris), aldrig <del>-stregprisen.
- Pris-FÆLDE 2: format 'kr.</span>1.195,00' — komma-decimal MED
  tusindtals-punktum. common.to_float tømmes ikke '1.195,00' sikkert →
  lokal to_price() normaliserer (dk-format) før to_float.
- Pris-FÆLDE 3: beløbet står EFTER valuta-spannet, uden <bdi> (Gila havde
  bdi, her er det </span>direkte).
- Billede: <img ... data-no-lazy="1" src="https://vordingborgvinhandel.dk/
  wp-content/..."> — IKKE lazy-load (heldigvis), src er reel.
  Domæne vordingborgvinhandel.dk = NYT remotePatterns-domæne (deploy krævet).
- Æske-fund i recon: '1888 Brugal Rom Doblemente Anejado Æske m/2 glas' —
  gaveæske m/ glas ER tilladt (Millonario-præcedensen) — men tjek navne-quizzen.

Kør:  python3.11 scripts/scrape/vordingborg.py   (NB: kræver Python 3.10+)
Output: scripts/import/vordingborg_import.sql
"""

import html as html_mod
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://vordingborgvinhandel.dk"
CATEGORY = f"{BASE}/vare-kategori/spiritus/rom/"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "vordingborg_import.sql"

TITLE_RE = re.compile(r'<h5 class="jet-woo-builder-archive-product-title"><a href="([^"]+)">(.*?)</a></h5>', re.S | re.I)
PRICE_INS_RE = re.compile(r'<ins[^>]*><span class="woocommerce-Price-amount amount">.*?kr\.</span>\s*([\d.,]+)</span>', re.S | re.I)
PRICE_RE = re.compile(r'jet-woo-product-price"><span class="woocommerce-Price-amount amount">.*?kr\.</span>\s*([\d.,]+)</span>', re.S | re.I)
IMG_RE = re.compile(r'<img[^>]*\ssrc="(https://vordingborgvinhandel\.dk/wp-content/[^"]+)"', re.I)


def to_price(text: str) -> float | None:
    """DK-format-normalisering før to_float: '1.195,00' → '1195.00'.
    Regel: hvis både komma og punktum findes, er punktum tusindtalsseparator
    (DK-konvention) — fjern punktummer, erstat komma med punktum."""
    t = text.strip()
    if not re.fullmatch(r"[\d.,]+", t):
        return to_float(t)
    if "," in t:
        t = t.replace(".", "").replace(",", ".")
    return to_float(t)


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def main() -> None:
    session = requests.Session()
    rows = []
    seen_urls: set[str] = set()
    page = 1
    while True:
        url = CATEGORY if page == 1 else f"{CATEGORY}page/{page}/"
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            print(f"  side {page}: 404 = katalog-slut, stopper")
            break
        r.raise_for_status()
        starts = list(re.finditer(r'<li class="jet-woo-builder-product[^"]*"', r.text, re.I))
        if page == 1:
            dbg = Path(__file__).resolve().parents[1] / "import" / "recon" / "etape3" / "vordingborg_debug_live.html"
            dbg.write_text(r.text, encoding="utf-8")
            print(f"  DEBUG: side 1 = {len(r.text)} tegn, {len(starts)} kort-matches, "
                  f"endelig URL: {r.url} — gemt som vordingborg_debug_live.html")
            if starts:
                first = r.text[starts[0].start():starts[0].start() + 1200]
                print(f"  DEBUG første kort-start:\n{first[:900]}")
            else:
                # hjælp til alternativ kort-markup: vis alle li-klasser
                lis = sorted(set(re.findall(r'<li class="([^"]*)"', r.text)))[:15]
                print(f"  DEBUG ingen kort-matches. li-klasser på siden: {lis}")
        parsed_on_page = 0
        for i, m in enumerate(starts):
            stock_class = m.group(0)
            block = r.text[m.end(): starts[i + 1].start() if i + 1 < len(starts) else len(r.text)]
            # NB: INGEN </li>-klip — kortets Elementor-template indeholder
            # indlejrede <li> (kategori-widget) FØR titlen (2026-12-20-fælde);
            # blokken bounds af næste kort-start i stedet.
            mt = TITLE_RE.search(block)
            if not mt:
                continue
            product_url = mt.group(1)
            if product_url in seen_urls:
                continue
            title = html_mod.unescape(strip_tags(mt.group(2))).strip()
            # <ins>-pris (udsalg) vinder over <del>-stregpris; ellers ren pris
            mp = PRICE_INS_RE.search(block) or PRICE_RE.search(block)
            price = to_price(mp.group(1)) if mp else None
            in_stock = "outofstock" not in stock_class and "instock" in stock_class
            img = None
            mi = IMG_RE.search(block)
            if mi:
                img = mi.group(1)
            seen_urls.add(product_url)
            volume_cl = to_volume_cl(title)
            abv = to_abv(title)
            rows.append({
                "name": title,
                "url": product_url,
                "price_dkk": price,
                "in_stock": in_stock,
                "volume_cl": volume_cl,
                "abv": abv,
                "image_url": img,
                "description": None,  # kort-excerpt er template-CSS-støj; PDP-kilder ved pipeline-runde
            })
            parsed_on_page += 1
        print(f"  side {page}: {parsed_on_page} produkter")
        if parsed_on_page == 0:
            break
        page += 1
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Vordingborg Vinhandel", "stg_vordingborg_dk", BASE,
        rows, str(OUT),
        extra_notes="WooCommerce + JetWooBuilder. Lagerstatus fra li-klasse (in/outofstock). "
                    "Pris: <ins>-beløb vinder over <del>-stregpris; DK-format '1.195,00' "
                    "normaliseres lokalt. Billeder: vordingborgvinhandel.dk/wp-content = "
                    "NYT remotePatterns-domæne (deploy påkrævet). Beskrivelser NULL i denne "
                    "runde (kort-markup er template-støj) — PDP-kilder ved pipeline-runde.",
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    n_price = sum(1 for r in rows if r["price_dkk"] is None)
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, uden pris: {n_price}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")
        print("  Navne-quiz (LÆS ALLE):")
        for r in rows:
            print(f"    {r['name']}")
    print("\n  HUSK: vordingborgvinhandel.dk skal i remotePatterns (next.config.ts) før deploy.")


if __name__ == "__main__":
    main()
