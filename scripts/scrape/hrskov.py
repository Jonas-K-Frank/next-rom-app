#!/usr/bin/env python3
"""Hr. Skov (www.hrskov.dk) scraper — Magento 2 (Etape 3, butik 29).

Rekognosceret 2026-12-20 mod recon/etape3/hrskov_rom.html (35 rom på ÉN
side; ingen pager fundet — scraperen tester alligevel ?p=2 forsigtigt):

- Kategori: /delikatesser/spiritus/rom ('Årgangsrom'). 35 kort.
- Kort: <div class="product-item-info"> (35 stk — stabil markør; 'item
  product product-item' var mindre entydig i markup).
- Navn/URL: <a class="product-item-link" href="https://www.hrskov.dk/...">
- Pris: data-price-amount="2995" — REN heltals-ØRE?? NEJ: DKK-heltal uden
  decimaler (2995 kr., 12995 kr.). NB Tjek: 379/849/1245 pænere som
  kroner end øre —Magento gemmer data-price-amount i visningsvalutaens
  hovedenhed her (ikke øre som CartEdge/Netto-fælden).
- Billede: <img class="product-image-photo" src="https://www.hrskov.dk/
  media/iopt/catalog/product/cache/.../....webp"> — media/iopt-mønster
  som Vinkyperen; www.hrskov.dk = NYT remotePatterns-domæne (deploy).
- LAGERSTATUS: ikke i kortene (kun ét globalt 'Available'-fund) →
  in_stock=TRUE antaget (Uhrskov/Glud-præcedensen).
- Navne-noter: Fanø Skibsrom i 35 cl / 70 cl / 4,5 L (kander!) + gaveæske
  m/2 glas — ALLE er separate produkter (formater holdes adskilt pr.
  magnum-reglen); BUMBU XO 35 cl; 'Lost Spirits ... inspired Rum' = reelle
  destilleri-rom (INTE en 'inspireret af'-likør), beholdes.
- PDP-berigelse: og:description + volumen/ABV scannes KUN i titel/
  beskrivelse (Magento-CSS-fælde gælder som altid).

Kør:  python3.11 scripts/scrape/hrskov.py   (NB: kræver Python 3.10+)
Output: scripts/import/hrskov_import.sql
"""

import html as html_mod
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://www.hrskov.dk"
CATEGORY = f"{BASE}/delikatesser/spiritus/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "hrskov_import.sql"

NAME_RE = re.compile(r'<a class="product-item-link" href="([^"]+)">([^<]*)</a>', re.I)
PRICE_RE = re.compile(r'data-price-amount="([\d.,]+)"', re.I)
IMG_RE = re.compile(r'product-image-photo[^>]*\ssrc="(https://www\.hrskov\.dk/media/[^"]+)"', re.I)
OG_DESC_RE = re.compile(r'<meta name="description" content="([^"]*)"', re.I)


def pdp_enrich(session: requests.Session, url: str) -> tuple[str | None, float | None, float | None]:
    try:
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            return None, None, None
        r.raise_for_status()
    except requests.RequestException as e:
        print(f"  ! PDP-fejl {url}: {e}")
        return None, None, None
    m = OG_DESC_RE.search(r.text)
    desc = html_mod.unescape(m.group(1)) if m else None
    return (clean_description(desc) if desc else None), to_volume_cl(desc), to_abv(desc)


def main() -> None:
    session = requests.Session()
    rows = []
    seen_urls: set[str] = set()
    page = 1
    while True:
        url = CATEGORY if page == 1 else f"{CATEGORY}?p={page}"
        r = session.get(url, headers=HEADERS, timeout=30)
        if r.status_code == 404:
            print(f"  side {page}: 404 = katalog-slut, stopper")
            break
        r.raise_for_status()
        starts = list(re.finditer(r'class="product-item-info"', r.text, re.I))
        parsed_on_page = 0
        for i, m in enumerate(starts):
            block = r.text[m.start(): starts[i + 1].start() if i + 1 < len(starts) else len(r.text)]
            mn = NAME_RE.search(block)
            mp = PRICE_RE.search(block)
            if not (mn and mp):
                continue
            product_url = mn.group(1)
            if product_url in seen_urls:
                continue
            title = html_mod.unescape(mn.group(2)).strip()
            price = to_float(mp.group(1))
            img = None
            mi = IMG_RE.search(block)
            if mi:
                img = mi.group(1)
            seen_urls.add(product_url)
            volume_cl = to_volume_cl(title)
            abv = to_abv(title)
            desc, pdp_vol, pdp_abv = pdp_enrich(session, product_url)
            if volume_cl is None:
                volume_cl = pdp_vol
            if abv is None:
                abv = pdp_abv
            rows.append({
                "name": title,
                "url": product_url,
                "price_dkk": price,
                "in_stock": True,  # ingen lagerstatus i Magento-kortene (præcedens)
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
        # ?p=N uden reel paginering leverer samme produkter → parsed 0 → stop
        page += 1
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Hr. Skov", "stg_hrskov_dk", BASE,
        rows, str(OUT),
        extra_notes="Magento 2. Pris fra data-price-amount (DKK-heltal). Billeder: "
                    "www.hrskov.dk/media/iopt (samme iopt-mønster som Vinkyperen) = "
                    "NYT remotePatterns-domæne (deploy påkrævet). in_stock=TRUE antaget "
                    "(ingen lagerstatus i kortene). Fanø-formater (35/70 cl/4,5 L) og "
                    "gaveæsker = separate produkter (formater holdes adskilt). "
                    "Lost Spirits 'inspired Rum' = reelle rom, IKKE likører — beholdes.",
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
        print("  Navne-quiz (LÆS ALLE):")
        for r in rows:
            print(f"    {r['name']}")
    print("\n  HUSK: www.hrskov.dk skal i remotePatterns (next.config.ts) før deploy.")


if __name__ == "__main__":
    main()
