#!/usr/bin/env python3
"""Vinkyperen (vinkyperen.dk) scraper — Magento Luma, ingen anti-bot.

Quirks (recon 2026-12-12, scripts/import/recon/etape2/vinkyperen_p1.html):
- Katalog: https://vinkyperen.dk/spiritus/rom?p=N — 36 produktkort pr. side
  (product-item-info). Paginering ?p=N til der ikke kommer nye.
- Navn+URL: <a class="product-item-link" href="...">NAVN</a>.
- Pris i kataloget: <span class="price">599,00</span> — 2 dec, komma.
- Produkt-URL'er: vinkyperen.dk/<slug> (ingen /product/ præfiks) — slugs kan
  ende på "-vinkyperen", navnet i kortet er det rigtige.
- Volumen/ABV: forsøgt fra produktside (spec-tabel/JSON-LD/fritekst),
  sidste fallback = navnet (som Uhrskov).
- Lagerstatus: produktside-tekst ("På lager"/"Ikke på lager") hvis synlig,
  ellers in_stock=TRUE antaget.
- Beskrivelse: <div id="description" ...> (Luma-standard) — \\n -> mellemrum
  via common.clean_description.
- html.unescape ved scrape-tid (Whiskyeksperten-lærdommen).

Kør:  python3 scripts/scrape/vinkyperen.py
Output: scripts/import/vinkyperen_import.sql
"""

import html
import re
import sys
import time
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import (
    coerce_stock, dedupe_rows, is_product_url, to_abv, to_float, to_volume_cl,
    write_import_sql,
)

BASE = "https://vinkyperen.dk"
# Multi-flaske-udelukkelser (Jonas' afgørelse 2026-12-07, Barlife-runden):
# kalendere/smagekasser er ikke enkeltflasker. Gaveæske m/ glas er OK.
EXCLUDE_NAME = re.compile(r"julekalender|smagekasse|kalender \d{4}", re.I)
CATALOG = "https://vinkyperen.dk/spiritus/rom"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "vinkyperen_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def catalog_cards(html_page: str, page_no: int) -> list[dict]:
    rows = []
    for m in re.finditer(
        r'<div class="product-item-info"[^>]*>(.*?)(?=<div class="product-item-info"|\Z)',
        html_page, re.S,
    ):
        card = m.group(1)
        m_name = re.search(r'<a\s+class="product-item-link"\s+href="([^"]+)"[^>]*>\s*(?:<[^>]+>\s*)*([^<]+)', card)
        if not m_name:
            continue
        url = m_name.group(1)
        if not url.startswith("http"):
            url = BASE + url
        if not is_product_url(url):
            continue
        m_price = re.search(r'<span class="price">\s*([\d.,]+)', card)
        m_img = re.search(r'src="(https?://[^"]+/(?:catalog/product|media)/[^"]+)"', card) or \
                re.search(r'data-src="(https?://[^"]+)"', card)
        rows.append({
            "name": html.unescape(m_name.group(2)).strip(),
            "url": url,
            "price_dkk": to_float(m_price.group(1)) if m_price else None,
            "in_stock": True,  # præciseres på produktsiden
            "volume_cl": None,
            "abv": None,
            "image_url": html.unescape(m_img.group(1)) if m_img else None,
            "description": None,
        })
    print(f"  Katalogside {page_no}: {len(rows)} produkter")
    return rows


def enrich_product(row: dict, session: requests.Session) -> dict:
    try:
        html_page = get(row["url"], session)
    except Exception as e:
        print(f"  ! {row['url']}: {e}")
        return row

    # VERIFICERET mod recon (guatemala-single-cask, 2026-12-12):
    # 1) JSON-LD Product: name, brand, image, offers.price, availability (InStock).
    #    Navnet bærer ABV ("... 58,9% - Bottled for Vinkyperen").
    # 2) Spec-tabel: <th ...>Flaskestr.</th><td ...>70 cl.</td>
    # 3) Beskrivelse: <div class="product attribute overview"> -> div.value
    import json as _json

    m_ld = re.search(
        r'<script type="application/ld\+json">\s*(\{"@context".*?"@type":"Product".*?\})\s*</script>',
        html_page, re.S,
    )
    if m_ld:
        try:
            p = _json.loads(m_ld.group(1))
            if p.get("name"):
                row["name"] = html.unescape(str(p["name"])).strip()
            offers = p.get("offers") or {}
            if offers.get("price") and row["price_dkk"] is None:
                row["price_dkk"] = to_float(str(offers["price"]))
            if offers.get("image") or p.get("image"):
                row["image_url"] = html.unescape(str(p.get("image") or offers["image"]))
            avail = str(offers.get("availability", ""))
            if "instock" in avail.lower():
                row["in_stock"] = True
            elif "outofstock" in avail.lower():
                row["in_stock"] = False
        except _json.JSONDecodeError:
            pass

    # volumen: Flaskestr.-rækken i spec-tabellen
    m = re.search(
        r'<th[^>]*>\s*Flaskestr\.?\s*</th>\s*<td[^>]*>([^<]+)</td>', html_page, re.I,
    )
    if m:
        row["volume_cl"] = to_volume_cl(m.group(1))
    # ABV: "Alkohol"-række, derefter navnet
    m = re.search(
        r'<th[^>]*>\s*Alkohol(?:procent|styrke)?\.?\s*</th>\s*<td[^>]*>([^<]+)</td>',
        html_page, re.I,
    )
    if m:
        row["abv"] = to_abv(m.group(1))
    if row["volume_cl"] is None:
        row["volume_cl"] = to_volume_cl(row["name"])
    if row["abv"] is None:
        row["abv"] = to_abv(row["name"])

    # beskrivelse: <div class="product attribute overview"> -> div.value
    m = re.search(
        r'<div[^>]*class="product attribute overview"[^>]*>.*?<div[^>]*class="value"[^>]*>(.*?)</div>',
        html_page, re.S,
    )
    if m:
        desc = re.sub(r"<[^>]+>", " ", m.group(1))
        row["description"] = desc if len(desc.strip()) > 40 else None

    # lagerstatus
    m = re.search(r"(På lager|Ikke på lager|Udsolgt|Kun \d+ på lager|Få på lager)", html_page, re.I)
    if m:
        row["in_stock"] = coerce_stock(m.group(1))

    # billede: og:image fallback
    if not row.get("image_url"):
        m = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html_page)
        if m:
            row["image_url"] = html.unescape(m.group(1))
    return row


def main() -> None:
    session = requests.Session()
    print("Vinkyperen: henter katalog…")
    rows: list[dict] = []
    page = 1
    while True:
        html_page = get(f"{CATALOG}?p={page}", session)
        found = catalog_cards(html_page, page)
        new = [r for r in found if not any(r["url"] == x["url"] for x in rows)]
        rows.extend(new)
        if not new:
            break
        page += 1
        if page > 40:  # sikkerhedsstop
            break
        time.sleep(0.5)

    rows = dedupe_rows(rows)
    excluded = [r for r in rows if EXCLUDE_NAME.search(r["name"])]
    rows = [r for r in rows if not EXCLUDE_NAME.search(r["name"])]
    for r in excluded:
        print(f"  Ekskluderet (multi-flaske): {r['name']}")
    print(f"Fundet {len(rows)} unikke produkter — henter produktsider…")
    for i, row in enumerate(rows, 1):
        rows[i - 1] = enrich_product(row, session)
        if i % 25 == 0:
            print(f"  {i}/{len(rows)}")
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r.get("image_url"))
    n_desc = sum(1 for r in rows if r.get("description"))
    write_import_sql(
        "Vinkyperen", "stg_vinkyperen_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, "
            f"beskrivelser: {n_desc}/{len(rows)}. "
            "Magento Luma; volumen/ABV-fallback via navn. in_stock=TRUE antaget hvor ikke synligt."
        ),
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, med beskrivelse: {n_desc}")


if __name__ == "__main__":
    main()
