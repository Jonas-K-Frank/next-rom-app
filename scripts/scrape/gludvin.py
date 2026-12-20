#!/usr/bin/env python3
"""Glud Vin (www.gludvin.dk) scraper — Odoo e-commerce (Etape 3, butik 27).

FØRSTE Odoo-butik i kataloget — ingen tidligere præcedens. Rekognosceret
2026-12-20 mod recon/etape3/gludvin_rom.html (20 rom pr. side, side 2-3 i pager).

Markup-fakta (verificeret mod rå HTML):
- Kategori: /shop/category/rom-rom-likor-33 (+ /page/2, /page/3...).
  NB kategorinavnet er 'Rom & rom LIKØR' → navne-gennemgang er obligatorisk;
  'Caramel Cream Liqueur' fanges af EXCLUDE_NAME automatisk.
- Kort: <td class="oe_product" ...> — blok til </td>.
- Navn: <a ... itemprop="name" href="/shop/<slug>?category=33" content="NAVN">
  (content-attributten er ren; href er RELATIV → BASE-præfiks, strip query).
- Pris: <span itemprop="price" style="display:none;">399.0</span> — ren
  punktum-decimal, SKAL bruges (den synlige 'kr 399,00' er komma-format).
- Billede: <img src="/web/image/product.template/<id>/image_512/..."> —
  RELATIV (Supervin-fælden!) → BASE-præfiks. Domæne www.gludvin.dk = NYT
  i remotePatterns ved deploy.
- LAGERSTATUS FINDES IKKE i kortene (hverken klasse eller tekst) →
  in_stock=TRUE antaget (Uhrskov/Føtex-præcedensen — noteret, ikke gættet:
  Odoo viser 'Udsolgt'-ribbon når et produkt er tomt; recon-siden havde ingen).
- Underbeskrivelse i kortet (itemprop="description", tynd) + PDP hentes for
  og:description/volumen/ABV — volumen/ABV scannes KUN i titel/beskrivelse,
  aldrig rå side (CSS-fælde).

Kør:  python3.11 scripts/scrape/gludvin.py   (NB: kræver Python 3.10+)
Output: scripts/import/gludvin_import.sql
"""

import html as html_mod
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://www.gludvin.dk"
CATEGORY = f"{BASE}/shop/category/rom-rom-likor-33"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "gludvin_import.sql"

NAME_RE = re.compile(r'itemprop="name"\s+href="([^"]+)"\s+content="([^"]*)"', re.I)
PRICE_RE = re.compile(r'itemprop="price"[^>]*>\s*([\d.]+)\s*<', re.I)
IMG_RE = re.compile(r'<img[^>]*\ssrc="([^"]+)"', re.I)
CARD_DESC_RE = re.compile(r'itemprop="description"[^>]*>([^<]*)<', re.I)
OG_DESC_RE = re.compile(r'<meta property="og:description" content="([^"]*)"', re.I)


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<br\s*/?>", " ", fragment)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def pdp_enrich(session: requests.Session, url: str) -> tuple[str | None, float | None, float | None]:
    try:
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            return None, None, None
        r.raise_for_status()
    except requests.RequestException as e:
        print(f"  ! PDP-fejl {url}: {e}")
        return None, None, None
    page = r.text
    desc = None
    m = OG_DESC_RE.search(page)
    if m:
        desc = html_mod.unescape(m.group(1))
    text = desc or ""
    volume_cl = to_volume_cl(text or None)
    abv = to_abv(text or None)
    return (clean_description(desc) if desc else None), volume_cl, abv


def main() -> None:
    session = requests.Session()
    rows = []
    seen_urls: set[str] = set()
    page = 1
    while True:
        url = CATEGORY if page == 1 else f"{CATEGORY}/page/{page}"
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            print(f"  side {page}: 404 = katalog-slut, stopper")
            break
        r.raise_for_status()
        starts = list(re.finditer(r'<td class="oe_product[^"]*"', r.text, re.I))
        if page == 1:
            dbg = Path(__file__).resolve().parents[1] / "import" / "recon" / "etape3" / "gludvin_debug_live.html"
            dbg.write_text(r.text, encoding="utf-8")
            print(f"  DEBUG: side 1 = {len(r.text)} tegn, {len(starts)} oe_product-matches, "
                  f"endelig URL: {r.url} — gemt som gludvin_debug_live.html")
            if starts:
                first = r.text[starts[0].start():starts[0].start() + 1200]
                print(f"  DEBUG første kort-start:\n{first[:900]}")
        parsed_on_page = 0
        for i, m in enumerate(starts):
            block = r.text[m.end(): starts[i + 1].start() if i + 1 < len(starts) else len(r.text)]
            block = block.split("</td>")[0]
            mn = NAME_RE.search(block)
            mp = PRICE_RE.search(block)
            if not (mn and mp):
                continue
            href = mn.group(1).split("?")[0]
            product_url = href if href.startswith("http") else BASE + href
            if product_url in seen_urls:
                continue
            title = html_mod.unescape(mn.group(2)).strip()
            price = to_float(mp.group(1))
            img = None
            mi = IMG_RE.search(block)
            if mi:
                src = mi.group(1)
                if not src.startswith("data:"):
                    img = src if src.startswith("http") else BASE + src
            seen_urls.add(product_url)
            volume_cl = to_volume_cl(title)
            abv = to_abv(title)
            desc = None
            md = CARD_DESC_RE.search(block)
            if md:
                desc = clean_description(strip_tags(md.group(1)))
            pdp_desc, pdp_vol, pdp_abv = pdp_enrich(session, product_url)
            if volume_cl is None:
                volume_cl = pdp_vol
            if abv is None:
                abv = pdp_abv
            if not desc:
                desc = pdp_desc
            rows.append({
                "name": title,
                "url": product_url,
                "price_dkk": price,
                "in_stock": True,  # Odoo viser ingen lagerstatus i kort (Uhrskov-præcedens)
                "volume_cl": volume_cl,
                "abv": abv,
                "image_url": img,
                "description": desc,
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
        "Glud Vin", "stg_gludvin_dk", BASE,
        rows, str(OUT),
        extra_notes="Odoo e-commerce (første Odoo-butik). Pris fra itemprop=price (ren decimal). "
                    "Billeder/billedstier RELATIVE → BASE-præfiks (Supervin-fælden); www.gludvin.dk "
                    "= NYT remotePatterns-domæne (deploy påkrævet). in_stock=TRUE antaget "
                    "(ingen lagerstatus i Odoo-kortene). Kategorien 'Rom & rom likør' → "
                    "navne-gennemgang kørt; likør-row fanges af EXCLUDE_NAME.",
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
        print("  Navne-quiz (Rom & rom LIKØR-kategori — LÆS ALLE for likør-krydssalg):")
        for r in rows:
            print(f"    {r['name']}")
    print("\n  HUSK: www.gludvin.dk skal i remotePatterns (next.config.ts) før deploy.")


if __name__ == "__main__":
    main()
