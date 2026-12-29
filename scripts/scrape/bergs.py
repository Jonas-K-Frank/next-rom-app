#!/usr/bin/env python3
"""Bergs Vinimport (bergs-vinimport.dk) scraper — Shopify (søster til dahls.py).

Rekognosceret 2026-12-19 (Etape 3, butik 25):
- /collections.json (2026-12-19) har KUN 'rom' som rom-kollektion — ingen
  cachaca-/brand-underkollektioner. Kandidater til næste runde-tjek:
  'specialiteter', 'gode-tilbud', 'vi-anbefaler' (verificér mod handles
  FØR udvidelse — ellers krydssalgs-bløder).
- Felter: standard-Shopify products.json. 54 rom i 'rom' (2026-12-19),
  prisspænd 219–2.649 kr., variant.available (bool), variant.price
  (punktum-decimal), variant.sku = EAN (til fremtidig stregkode-fusion —
  staging har ingen kolonne, notér kun).
- QUIRK 1: body_html er ren dansk PROSA uden spec-tabeller (modsat Østerbro).
  Volumen/ABV parses fra TITLEN først (Østerbro-lærdom), derefter
  body-tekst-scan. Forvent mange volumen-NULL (Dahls-mønster).
- QUIRK 2: body_html indeholder BLØDE BINDESTREGER (U+00AD, "smags­nuancer")
  og er SOMETIMES null — strippes altid i beskrivelsesrensningen.
- QUIRK 3 (FÆLDE): variant.grams = 1500 for en 70 cl-flaske (emballagevægt)
  — må ALDRIG bruges som volumen. Ignoreres bevidst.
- QUIRK 4: compare_at_price = stregpris — IGNORÉRES (Dahls-reglen).
- QUIRK 5: butikken har selv en dublet: "Ron Cartavio XO 18 års" findes
  to gange med samme pris — dedupe_rows klarer det (navn+volumen-nøgle).
- Billeder: p.image.src / images[].src på cdn.shopify.com — allerede i
  remotePatterns, intet deploy nødvendigt.
- Kendte navne-til-manuel-gennemgang (sanity-print): "Mez - Clado"-serien
  (dansk serie m/ choko/jule-editions — kategoriusikker), "Old St. Croix
  Rum Cream 17%" (fløde-likør-suspekt — Kj&S 'Rum Cream Liqueur' blev
  ekskluderet; fanges IKKE af EXCLUDE_NAME uden 'liqueur'-ordet!),
  "Marsk Orangerom sød", "Meticho rom m citron/appelsin", "Arcana Ananas"
  (smagsvarianter — Vinhuset-præcedens: MED i kataloget).

Kør:  python3.11 scripts/scrape/bergs.py   (NB: kræver Python 3.10+)
Output: scripts/import/bergs_import.sql
"""

import html as html_mod
import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import clean_description, dedupe_rows, is_product_url, to_float, to_abv, to_ean, to_volume_cl, write_import_sql

BASE = "https://bergs-vinimport.dk"
# Kun 'rom' verificeret via /collections.json 2026-12-19 (se docstring).
COLLECTIONS = ("rom",)
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "bergs_import.sql"
PAGE_LIMIT = 250
SOFT_HYPHEN = "\u00ad"


def strip_tags(fragment: str | None) -> str:
    """HTML -> tekst: unescape entities, fjern tags + bløde bindestreger."""
    if not fragment:
        return ""
    text = fragment.replace(SOFT_HYPHEN, "")
    text = re.sub(r"<br\s*/?>", " ", text)
    text = re.sub(r"</(p|div|tr|h\d)>", " ", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    text = html_mod.unescape(text)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def spec_volume_abv(title: str, body_html: str | None) -> tuple[float | None, float | None]:
    """Volumen/ABV fra TITLEN først (Østerbro-lærdom), derefter body-tekst.
    NB: ingen spec-tabeller hos Bergs — og variant.grams er en FÆLDE
    (emballagevægt, fx 1500 g for 70 cl) og bruges ALDRIG."""
    body_text = strip_tags(body_html)
    volume_cl = to_volume_cl(title) or to_volume_cl(body_text or None)
    abv = to_abv(title) or to_abv(body_text or None)
    return volume_cl, abv


def description_from_body(body_html: str | None) -> str | None:
    # Bløde bindestreger strippes i strip_tags (Bergs-quirk 2).
    return clean_description(strip_tags(body_html) or None)


def main() -> None:
    session = requests.Session()
    rows = []
    seen_handles: set[str] = set()
    for coll in COLLECTIONS:
        page = 1
        while True:
            url = f"{BASE}/collections/{coll}/products.json?page={page}&limit={PAGE_LIMIT}"
            # 429 = throttle (krop 'local_rate_limited', Østerbro/Dahls-lærdom)
            products = None
            for attempt in range(1, 4):
                r = session.get(url, headers=HEADERS, timeout=30)
                if r.status_code != 429:
                    break
                wait = 30 * attempt
                print(f"  {coll} side {page}: 429 throttle — venter {wait} s (forsøg {attempt}/3)")
                time.sleep(wait)
            else:
                print(f"  {coll}: fortsat throttlet efter 3 forsøg — springer over (kør igen senere)")
                break
            r.raise_for_status()
            try:
                products = r.json().get("products", [])
            except (json.JSONDecodeError, ValueError):
                print(f"  ! {coll} side {page}: ugyldig JSON — stopper")
                break
            if not products:
                break
            print(f"  {coll} side {page}: {len(products)} produkter")
            for p in products:
                handle = p.get("handle", "")
                if not handle or handle in seen_handles:
                    continue
                product_url = f"{BASE}/products/{handle}"
                if not is_product_url(product_url):
                    continue
                variants = p.get("variants") or []
                v0 = variants[0] if variants else {}
                price = to_float(str(v0.get("price", "")) or p.get("price", ""))
                available = v0.get("available")
                in_stock = bool(available) if isinstance(available, bool) else (v0.get("available") is not False)
                body_html = p.get("body_html")
                title = (p.get("title") or "").strip()
                volume_cl, abv = spec_volume_abv(title, body_html)
                image = p.get("image") or {}
                image_src = image.get("src") if isinstance(image, dict) else None
                if not image_src:
                    for img in p.get("images") or []:
                        if isinstance(img, dict) and img.get("src"):
                            image_src = img["src"]
                            break
                seen_handles.add(handle)
                rows.append({
                    "name": title,
                    "url": product_url,
                    "price_dkk": price,
                    "in_stock": in_stock,
                    "volume_cl": volume_cl,
                    "abv": abv,
                    "image_url": image_src,
                    "description": description_from_body(body_html),
                    "ean": to_ean(v0.get("sku")),
                })
            if len(products) < PAGE_LIMIT:
                break
            page += 1
            time.sleep(0.5)

    rows = dedupe_rows(rows)
    write_import_sql(
        "Bergs Vinimport", "stg_bergs_dk", BASE,
        rows, str(OUT),
        extra_notes="Shopify products.json (kun 'rom'-kollektionen verificeret 2026-12-19). "
                    "Billeder: cdn.shopify.com (allerede i remotePatterns). "
                    "in_stock fra variants[0].available (bool, aldrig NULL). "
                    "variant.grams er emballagevægt — bruges ALDRIG som volumen. "
                    "variant.sku = EAN gemt i staging (renset via to_ean). "
                    "compare_at_price ignoreres (stregpris).",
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
        print("  Navne-quiz (til krydssalgskontrol — LÆS ALLE, små butikker):")
        for r in rows:
            print(f"    {r['name']}")
    print("\n  MANUEL GENNEMGANG-FLAG (se docstring):")
    print("   - 'Old St. Croix Rum Cream 17%' = fløde-likør-suspekt (Kj&S-præcedens: ekskludér?)")
    print("   - 'Mez - Clado'-serien = kategoriusikker — tjek PDP'er")


if __name__ == "__main__":
    main()
