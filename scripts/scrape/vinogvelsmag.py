#!/usr/bin/env python3
"""Vinogvelsmag.dk scraper — WooCommerce (2010 Vin & Velsmag).

Rekognoscering 2026-12-06 (via server-renderet produktside, aldersport
er gennemtrængelig — indhold er i HTML'et):
- WooCommerce-markup (samme platform som Kokkens Vinhus -> kokkens.py-mønster).
- Katalog: /product-category/rom/ (+ underkategorier 'Rom - De Vestindiske
  Øer' m.fl. — kategorisiden viser products; ~54 rom iflg. rekognoscering).
- Produktside: h1 = navn, pris "325,00 kr" (dansk komma-format -> to_float),
  lagerstatus "På lager" / "Ikke på lager", beskrivelse + 'Yderligere
  information'-tabel (Indhold: "40%" + land + brand).
- Navne indeholder ofte volumen+ABV ("Brugal 1888 (ny) 40%, 70cl") ->
  to_volume_cl/to_abv på navn; ABV kan også komme fra Indhold-cellen.
- VERIFICÉR PÅ MAC FØR FØRSTE IMPORT: produkt-URL-sti (/produkt/ vs /product/),
  paginering (/page/2/), JSON-LD-tilstedeværelse. Sanity-printet afslører
  afvigelser (0 rækker = galt URL-mønster).

Kør:  python3.11 scripts/scrape/vinogvelsmag.py   (kræver Python 3.10+)
Output: scripts/import/vinogvelsmag_import.sql
"""

import html as html_mod
import json
import re
import sys
import time
from pathlib import Path
from urllib.parse import quote

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import coerce_stock, dedupe_rows, is_product_url, to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://www.vinogvelsmag.dk"  # NB: www! (non-www + /product-category/ redirecter)
# Kategori-URL: dansk WooCommerce slug 'produkt-kategori' (som Kokkens);
# /product-category/rom/ gætter-redirecter til et enkelt produkt (verificeret
# 2026-12-06) og må ALDRIG bruges. Fallbacks afprøves i rækkefølge.
CATALOG_CANDIDATES = (
    "https://www.vinogvelsmag.dk/produkt-kategori/rom/",
    "https://www.vinogvelsmag.dk/kategori/spiritus/rom/",
    "https://www.vinogvelsmag.dk/kategori/rom/",
)
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "vinogvelsmag_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    # WordPress er UTF-8; ellers gætter requests latin-1 og laver kropsel-tegn
    # i billed-URLs ('642% foran æske' -> '642?foran') som så 404'er
    r.encoding = "utf-8"
    return r.text


def find_catalog(session: requests.Session) -> str:
    """Find den kategori-URL der viser produkt-GRID (ikke redirecter til ét produkt)."""
    for cand in CATALOG_CANDIDATES:
        r = session.get(cand, headers=HEADERS, timeout=30, allow_redirects=True)
        if r.status_code != 200:
            print(f"  {cand}: HTTP {r.status_code} — prøver næste")
            continue
        n_links = len(re.findall(r'href="[^"]*/produkt/[^"]+"', r.text))
        # Redirectet den til et enkelt produkt? (WordPress 'guess-redirect')
        landed_on_product = re.search(r"/produkt/[^/]+/?$", r.url) is not None
        print(f"  {cand} -> {r.url}: {n_links} produktlinks")
        if n_links > 0 and not landed_on_product:
            return cand
    raise RuntimeError(
        "Ingen kategori-URL viste produktlinks — kør: "
        "curl -s https://www.vinogvelsmag.dk/produkt-kategori/rom/ | grep -o 'href=\"[^\"]*/produkt/[^\"]*\"' | head"
    )


def jsonld_products(html: str) -> list[dict]:
    """Find alle JSON-LD Product-noder (kokkens.py-mønster)."""
    out = []
    for m in re.finditer(r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>', html, re.S):
        try:
            data = json.loads(m.group(1))
        except json.JSONDecodeError:
            continue
        items = data if isinstance(data, list) else [data]
        for item in items:
            if not isinstance(item, dict):
                continue
            if item.get("@type") in ("Product", ["Product"]):
                out.append(item)
            for sub in item.get("@graph", []) if isinstance(item.get("@graph"), list) else []:
                if isinstance(sub, dict) and sub.get("@type") in ("Product", ["Product"]):
                    out.append(sub)
    return out


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<[^>]+>", " ", fragment)
    # Dobbelt-escapede entities ('&amp;amp;' = '&'): unescape til stabilisering
    # (vinogvelsmag Escaper navne to gange — fundet 2026-12-06)
    for _ in range(3):
        new = html_mod.unescape(text)
        if new == text:
            break
        text = new
    return re.sub(r"\s+", " ", text).strip()


def main() -> None:
    session = requests.Session()
    catalog = find_catalog(session)
    print(f"Katalog: {catalog}")
    product_urls: list[str] = []
    for page in range(1, 12):
        try:
            page_url = catalog if page == 1 else f"{catalog}page/{page}/"
            html = get(page_url, session)
        except requests.HTTPError as e:
            if e.response is not None and e.response.status_code == 404:
                break
            raise
        # Links kan være absolutte ELLER relative; produkt-URLs = /produkt/<slug>/
        links = re.findall(r'href="((?:https?://(?:www\.)?vinogvelsmag\.dk)?/produkt/[^"/?#]+/?)"', html)
        links = [u if u.startswith("http") else BASE + u for u in links]
        # dict.fromkeys deduper INDEN for siden (hvert produkt er linket 2x på
        # kategorisiden: billede-anker + titel-anker — gav 70 rækker for 35
        # produkter i første kørsel 2026-12-06), og 'not in' fjerner de gamle.
        new = [u for u in dict.fromkeys(links) if u not in product_urls and is_product_url(u)]
        product_urls.extend(new)
        print(f"  Katalogside {page}: {len(new)} nye produktlinks")
        if not new:
            break
        time.sleep(0.5)

    print(f"Fundet {len(product_urls)} produktsider — henter…")
    rows = []
    for i, url in enumerate(product_urls, 1):
        try:
            html = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue

        prods = jsonld_products(html)
        p = prods[0] if prods else {}
        offers = p.get("offers") or {}
        if isinstance(offers, list):
            offers = offers[0] if offers else {}

        # Navn: JSON-LD -> h1 (WooCommerceThemefaldgrube: relaterede varers navne
        # i bunden af siden — h1 er ALTID hovedproduktet)
        name = (p.get("name") or "").strip()
        if not name:
            m_name = re.search(r"<h1[^>]*>(.*?)</h1>", html, re.S)
            name = strip_tags(m_name.group(1)) if m_name else ""
        if not name:
            print(f"  ? {url}: hverken JSON-LD Product eller h1 — SPRINGER OVER")
            continue
        # Navnet kan komme fra JSON-LD OG være dobbelt-escaped ('&amp;amp;')
        name = strip_tags(name)
        # Diagnostik: er denne side overhovedet en rom? (produktsidens
        # breadcrumb/kategoritekst) — sender non-rom med til manuel rydning
        m_breadcrumb = re.search(r"<title>(.*?)</title>", html, re.S)
        title = strip_tags(m_breadcrumb.group(1)) if m_breadcrumb else ""

        # Pris: JSON-LD offers.price -> itemprop/price meta -> synlig "N,00 kr"
        price = to_float(str(offers.get("price", "")))
        if price is None:
            m_price = re.search(r'itemprop="price"[^>]*content="([\d.,]+)"', html)
            if not m_price:
                m_price = re.search(r'content="([\d.,]+)"[^>]*itemprop="price"', html)
            if not m_price:
                m_price = re.search(r'<h1.*?</h1>.*?(\d[\d.,]*)\s*kr', html, re.S)
            price = to_float(m_price.group(1)) if m_price else None

        # Lager: JSON-LD availability -> teksten 'På lager'/'Ikke på lager'
        avail = str(offers.get("availability", ""))
        m_stock = re.search(r"(Ikke på lager|På lager)", html)
        if "instock" in avail.lower():
            in_stock = True
        elif "outofstock" in avail.lower():
            in_stock = False
        elif m_stock:
            in_stock = coerce_stock(m_stock.group(1))
        else:
            in_stock = True  # ukendt -> TRUE (friskhedsfilter håndterer stale)

        # Volumen/ABV: navnet først ("... 40%, 70cl"), derefter Indhold-tabel
        volume_cl = to_volume_cl(name)
        abv = to_abv(name)
        m_ind = re.search(r"Indhold\s*\|?\s*</[^>]+>\s*<[^>]*>\s*(?:40%|[^\d]*)([\d.,]+\s*%)", strip_tags(html) or "")
        if abv is None and m_ind:
            abv = to_abv(m_ind.group(1))

        # Billede: JSON-LD image -> og:image
        image = p.get("image")
        if isinstance(image, dict):
            image_src = image.get("url") or image.get("contentUrl")
        elif isinstance(image, str):
            image_src = image
        else:
            image_src = None
        if not image_src:
            m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html)
            image_src = m_img.group(1) if m_img else None
        # Percent-encod unicode i billed-URLs (æøå/% i filnavne) så de er gyldige
        if image_src:
            image_src = quote(image_src, safe=":/?&=%#")

        # Beskrivelse: JSON-LD description -> 'Beskrivelse'-sektion
        desc = p.get("description")
        if not desc:
            m_desc = re.search(r"Beskrivelse\s*</[^>]+>(.*?)(?:Anmeldelser|Yderligere information)", html, re.S)
            desc = strip_tags(m_desc.group(1)) if m_desc else None

        rows.append({
            "name": name,
            "url": p.get("url") or url,
            "price_dkk": price,
            "in_stock": bool(in_stock),
            "volume_cl": volume_cl,
            "abv": abv,
            "image_url": image_src,
            "description": desc,
        })
        if i % 25 == 0:
            print(f"  {i}/{len(product_urls)}")
        time.sleep(0.3)

    n_pre = len(rows)
    rows = dedupe_rows(rows)
    print(f"\nFør dedupe: {n_pre} rækker, efter: {len(rows)} (tab = navne-kollisioner)")
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    n_price = sum(1 for r in rows if r["price_dkk"] is None)
    # Diagnostik: navneliste til manuel gennemgang (er alt reelt ROM?)
    print("\nNavneliste til gennemsyn (ikke-rom = kassér i staging):")
    for r in rows:
        print(f"  - {r['name']}")
    write_import_sql(
        "2010 Vin & Velsmag", "stg_vinogvelsmag_dk", "https://www.vinogvelsmag.dk",
        rows, str(OUT),
        extra_notes="WooCommerce (kokkens.py-mønster). Billededomæne: VERIFICÉR mod levende DB "
                    "efter import (split_part-query) før produktions-push!",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, uden pris: {n_price}")


if __name__ == "__main__":
    main()
