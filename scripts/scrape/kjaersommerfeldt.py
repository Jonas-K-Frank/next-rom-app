#!/usr/bin/env python3
"""Kjær & Sommerfeldt (kjaersommerfeldt.dk) scraper — Nuxt + JSON-LD ItemList.

FORUDSÆTNING: Kun at køre efter Jonas' Content-Signals-godkendelse
(robots.txt: search=yes, ai-train=no, use=reference — katalog-brug er
dækket af 'search', vi træner aldrig. Aftale 2026-12-12: spring over
ved tvivl).

Quirks (recon 2026-12-12, scripts/import/recon/etape2/kjaersommerfeldt_p1.html):
- Sitet er Nuxt/SSR men katalogsiden indlejrer FULD JSON-LD ItemList med
  Product-noder: url (/spiritus/rom/<slug>/p-<id>/), name, image[0]
  (cdn.kjaersommerfeldt.dk -> TILFØJ i remotePatterns!), description,
  sku, offers.price + offers.availability (InStock).
- 20 produkter pr. side (ListItem position 0-19); paginering med
  ?productPage=N (verificeret af Jonas 2026-12-12 — ?page=N bliver IGNORERET
  af Nuxt-sitet, så tjek ALTID paginerings-parameteren i browserens side-2-URL
  før scrape; kataloget har 53 rom på 3 sider).
- Volumen/ABV er IKKE i ItemList -> parse fra navnet (volumen ofte NULL,
  som Uhrskov/Dahls).
- www-domænet (redirect fra non-www).

Kør:  python3 scripts/scrape/kjaersommerfeldt.py
Output: scripts/import/kjaersommerfeldt_import.sql
"""

import json
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://www.kjaersommerfeldt.dk"
CATALOG = "https://www.kjaersommerfeldt.dk/spiritus/rom/c-33803/"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "kjaersommerfeldt_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def itemlist_products(html_page: str) -> list[dict]:
    """Udtræk Product-noder fra JSON-LD ItemList."""
    out = []
    for m in re.finditer(
        r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>',
        html_page, re.S,
    ):
        try:
            data = json.loads(m.group(1))
        except json.JSONDecodeError:
            continue
        items = data if isinstance(data, list) else [data]
        for item in items:
            if not isinstance(item, dict):
                continue
            if item.get("@type") == "ItemList":
                for li in item.get("itemListElement", []):
                    if isinstance(li, dict) and isinstance(li.get("item"), dict) \
                            and li["item"].get("@type") == "Product":
                        out.append(li["item"])
            elif item.get("@type") == "Product":
                out.append(item)
    return out


def main() -> None:
    session = requests.Session()
    print("Kjær & Sommerfeldt: henter katalog…")
    rows: list[dict] = []
    seen_urls: set[str] = set()
    page = 1
    while True:
        url = CATALOG if page == 1 else f"{CATALOG}?productPage={page}"
        try:
            html_page = get(url, session)
        except Exception as e:
            print(f"  ! {url}: {e}")
            break
        products = itemlist_products(html_page)
        new = 0
        for p in products:
            p_url = p.get("url") or ""
            if not p_url or not p.get("name"):
                continue
            if not p_url.startswith("http"):
                p_url = BASE + p_url
            if p_url in seen_urls:
                continue
            seen_urls.add(p_url)
            offers = p.get("offers") or {}
            availability = str(offers.get("availability", ""))
            images = p.get("image") or []
            image = images[0] if images and isinstance(images[0], str) else None
            name = p["name"].strip()
            # NB: Kj&S's JSON-LD "name" er OFTE uden brand ("12 YO Rum",
            # "Anejo 3 YO Rum") — brandet står kun i URL-sluggen. Byg
            # derfor det fulde navn fra sluggen: /rom/el-dorado-12-yo-rum/
            # → "El Dorado 12 YO Rum". Volumen/ABV parses stadig fra
            # navnet (sluggen indeholder dem, når butikken har dem).
            m_slug = re.search(r"/rom/([^/]+)/p-\d+", p_url)
            if m_slug:
                slug_name = m_slug.group(1).replace("-", " ")
                slug_name = re.sub(r"\byo\b", "YO", slug_name, flags=re.IGNORECASE)
                slug_name = " ".join(
                    w if w.isupper() or not w[:1].isalpha() else w[:1].upper() + w[1:]
                    for w in slug_name.split()
                )
                if slug_name.lower() != name.lower() and len(slug_name) > len(name):
                    name = slug_name
            rows.append({
                "name": name,
                "url": p_url,
                "price_dkk": to_float(str(offers.get("price", ""))),
                "in_stock": "outofstock" not in availability.lower()
                            and "soldout" not in availability.lower(),
                "volume_cl": to_volume_cl(name),
                "abv": to_abv(name),
                "image_url": image,
                "description": p.get("description"),
            })
            new += 1
        print(f"  Katalogside {page}: {new} nye produkter")
        if not new:
            break
        page += 1
        if page > 30:  # sikkerhedsstop
            break
        time.sleep(0.5)

    # ------------------------------------------------------------------
    # PDP-BERIGELSE (2026-12-13): ItemList mangler volumen/ABV, og navne
    # mangler ofte brand. PDP'ernes rå HTML har dataene i Nuxt-payload-JSON
    # (spec-DOM'en hydreres først i browseren):
    #   - bottleSizeDescription:"70 cl"        -> volumen
    #   - alcoholPercentage:{value:"40"        -> ABV
    #   - originCountry:"Dominikanske Republik" -> land
    #   - JSON-LD @graph: brand.name for DENNE produkts URL
    # Brand + land går til sidecar-TSV (stage-tabellen har ikke kolonner
    # til dem) — bruges til reparations-SQL efter import.
    # ------------------------------------------------------------------
    print("PDP-berigelse: henter volume/ABV/brand/land fra hver produktside…")
    sidecar = OUT.parent / "kjaersommerfeldt_pdp_data.tsv"
    with open(sidecar, "w", encoding="utf-8") as fh:
        fh.write("url\tbrand\tland\tvolume_cl\tabv\n")
        for i, r in enumerate(rows, 1):
            try:
                pdp_html = get(r["url"], session)
            except Exception as e:
                print(f"  ! PDP-fejl {r['url'][:70]}: {e}")
                fh.write(f"{r['url']}\t\t\t\t\n")
                time.sleep(0.3)
                continue

            # Spec-data ligger i Nuxt-payload-JSON i rå HTML (spec-DOM'en
            # hydreres først i browseren — recon 2026-12-13):
            #   bottleSizeDescription:"70 cl"
            #   alcoholPercentage:{value:"40"
            #   originCountry:"Dominikanske Republik"
            m_stoerrelse = re.search(r'bottleSizeDescription:"([^"]+)"', pdp_html)
            if m_stoerrelse:
                v = to_volume_cl(m_stoerrelse.group(1))
                if v:
                    r["volume_cl"] = v
            m_abv = re.search(r'alcoholPercentage:\{value:"([\d.,]+)"', pdp_html)
            if m_abv:
                # to_abv kræver %-tegn (med vilje ved navne-parsning —
                # "Recipe No 140" maa ikke blive ABV!). Fra det strukturerede
                # payload-felt er tallet garanteret en procent: sæt % på.
                a = to_abv(m_abv.group(1) + "%")
                if a:
                    r["abv"] = a

            # Brand: JSON-LD @graph-Product for NETOP denne URL
            brand = ""
            for m in re.finditer(
                r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>',
                pdp_html, re.S,
            ):
                try:
                    data = json.loads(m.group(1))
                except json.JSONDecodeError:
                    continue
                graphs = data if isinstance(data, list) else [data]
                for g in graphs:
                    if not isinstance(g, dict):
                        continue
                    for prod in g.get("@graph", [g]):
                        if (isinstance(prod, dict)
                                and prod.get("@type") == "Product"
                                and isinstance(prod.get("offers"), dict)
                                and prod["offers"].get("url", "").rstrip("/")
                                    == r["url"].rstrip("/")):
                            b = prod.get("brand")
                            if isinstance(b, dict):
                                brand = (b.get("name") or "").strip()
                            elif isinstance(b, str):
                                brand = b.strip()
                            break
                    if brand:
                        break
                if brand:
                    break

            # Land: originCountry fra Nuxt-payloaden
            m_land = re.search(r'originCountry:"([^"]+)"', pdp_html)
            land = m_land.group(1).strip() if m_land else ""

            fh.write(f"{r['url']}\t{brand}\t{land}\t"
                     f"{r['volume_cl'] if r['volume_cl'] is not None else ''}\t"
                     f"{r['abv'] if r['abv'] is not None else ''}\n")
            if i % 10 == 0:
                print(f"  … {i}/{len(rows)}")
            time.sleep(0.3)
    print(f"Sidecar (brand/land/volumen/ABV): {sidecar}")

    path = write_import_sql(
        "Kjær & Sommerfeldt", "stg_kjaersommerfeldt_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            "JSON-LD ItemList fra Nuxt-SSR + PDP-berigelse (2026-12-13): "
            "volumen/ABV fra spec-blok, brand/land til sidecar-TSV "
            "(kjaersommerfeldt_pdp_data.tsv) til reparations-SQL. "
            "in_stock fra offers.availability. "
            "Billeder på cdn.kjaersommerfeldt.dk -> TILFØJ i remotePatterns (deploy kræves)."
        ),
    )
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r.get("image_url"))
    print(f"\nFærdig: {len(rows)} rækker -> {path}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}")


if __name__ == "__main__":
    main()
