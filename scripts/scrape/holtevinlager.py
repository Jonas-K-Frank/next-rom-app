#!/usr/bin/env python3
"""Holte Vinlager (holtevinlager.dk) scraper — custom server-renderet platform.

Quirks (recon 2026-12-12, scripts/import/recon/etape2/holtevinlager_p1.html):
- Katalog: https://www.holtevinlager.dk/rom/?page=N (paginering via
  rel="next"; ~24 hovedkort pr. side + "Mest populære"/relaterede-blokke).
- Kun hovedlisten har data-pageindex="N" på kort-containeren -> brug KUN
  kort med data-pageindex (ellers kommer relaterede lister med som "nye"
  produkter, selvom de er dubletter).
- Navn: <a class="item__name-link" href="...">NAVN</a>
- Pris: div.item__price (aktuelt); div.item__prev-price = stregpris (IGNORÉR).
- URL'er er RELATIVE -> prepend https://www.holtevinlager.dk.
- Billeder: data-srcset på fotoagent.dk — vælg største kandidat
  (custom1/mega > large > medium > small). NB: www.fotoagent.dk skal
  tilføjes i remotePatterns i next.config.ts!
- Volumen/ABV/beskrivelse: hentes på produktsiderne (spec-tabel/JSON-LD
  med fallbacks — VERIFICÉR mod én produktside før fuld kørsel).
- Lagerstatus: ikke synlig i katalog -> in_stock=TRUE antaget (som Uhrskov)
  medmindre produktsiden siger andet.
- Navne bruger unicode (Cachaña, Compañero) — html-unescape ved scrape-tid.

Kør:  python3 scripts/scrape/holtevinlager.py
Output: scripts/import/holtevinlager_import.sql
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

BASE = "https://www.holtevinlager.dk"
# Multi-flaske-udelukkelser (Jonas' afgørelse 2026-12-07, Barlife-runden):
# kalendere/smagekasser er ikke enkeltflasker. Gaveæske m/ glas er OK.
EXCLUDE_NAME = re.compile(r"julekalender|smagekasse|kalender \d{4}", re.I)
CATALOG = "https://www.holtevinlager.dk/rom/"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
    "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
}
OUT = Path(__file__).resolve().parents[1] / "import" / "holtevinlager_import.sql"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def best_image(srcset: str) -> str | None:
    """Vælg største kandidat ud af et data-srcset ('url 260w, url 760w, ...')."""
    candidates = re.findall(r"(https?://\S+?)\s+\d+w", srcset)
    if not candidates:
        return None
    return html.unescape(candidates[-1])


def catalog_cards(html_page: str, page_no: int) -> list[dict]:
    """Pars kun kort med data-pageindex (hovedlisten, ikke relaterede blokke)."""
    rows = []
    for m in re.finditer(
        r'<div[^>]*data-pageindex="\d+"[^>]*data-guid="(\d+)"[^>]*>.*?'
        r'(?=<div[^>]*data-pageindex=|\Z)',
        html_page, re.S,
    ):
        card = m.group(0)
        m_name = re.search(
            r'<a class="item__name-link" href="([^"]+)"[^>]*>([^<]+)</a>', card
        )
        if not m_name:
            continue
        url = m_name.group(1)
        if not url.startswith("http"):
            url = BASE + url
        if not is_product_url(url):
            continue
        # aktuel pris = item__price; prev-price er stregpris og ignoreres
        m_price = re.search(
            r'<div class="item__price">.*?<a[^>]*>([\d.,]+)</a>', card, re.S
        )
        m_img = re.search(r'data-srcset="([^"]+)"', card)
        rows.append({
            "name": html.unescape(m_name.group(2)).strip(),
            "url": url,
            "price_dkk": to_float(m_price.group(1)) if m_price else None,
            "in_stock": True,  # ikke synlig i katalog — præciseres på produktsiden
            "volume_cl": None,
            "abv": None,
            "image_url": best_image(m_img.group(1)) if m_img else None,
            "description": None,
        })
    print(f"  Katalogside {page_no}: {len(rows)} produkter")
    return rows


def enrich_product(row: dict, session: requests.Session) -> dict:
    """Volumen/ABV/beskrivelse/lagerstatus fra produktsiden."""
    try:
        html_page = get(row["url"], session)
    except Exception as e:
        print(f"  ! {row['url']}: {e}")
        return row

    # VERIFICERET mod recon (cdi-port-mourant-guyana-9):
    # item-pim__entity-par: "Flaskestørrelse" -> "70 cl", "Alkohol" -> "55,9%".
    # Entiteterne findes to gange (mobil/desktop) -> findall + first match.
    pim_pairs = re.findall(
        r'item-pim__name">\s*([^<]+?)\s*</div>\s*<div class="item-pim__value">([^<]*)',
        html_page,
    )
    pim = {k.strip().lower(): v.strip() for k, v in pim_pairs}
    m_vol = next((v for k, v in pim_pairs if "flaske" in k.lower()), None)
    if m_vol:
        row["volume_cl"] = to_volume_cl(m_vol)
    m_abv = next((v for k, v in pim_pairs if "alkohol" in k.lower()), None)
    if m_abv:
        row["abv"] = to_abv(m_abv)
    # fallback: navnet (som Uhrskov) — ingen fritekst-scan (risiko for at ramme
    # relaterede produkters "70 cl"-data; NULL er bedre end forkert volumen)
    if row["volume_cl"] is None:
        row["volume_cl"] = to_volume_cl(row["name"])
    if row["abv"] is None:
        row["abv"] = to_abv(row["name"])

    # beskrivelse: div.item-description__content -> description-wrapper
    # (stop ved "Vis mere"-toggle; \n -> mellemrum via common)
    m = re.search(
        r'<div class="item-description__content">.*?<div class="description-wrapper[^"]*">(.*?)</div>\s*<div class="blinder"',
        html_page, re.S,
    )
    if m:
        desc = re.sub(r"<[^>]+>", " ", m.group(1))
        row["description"] = desc if len(desc.strip()) > 40 else None

    # lagerstatus hvis synlig
    m = re.search(r"(På lager|Udsolgt|Ikke på lager|Snart på lager)", html_page)
    if m:
        row["in_stock"] = coerce_stock(m.group(1))

    # billede: og:image som fallback
    if not row.get("image_url"):
        m = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html_page)
        if m:
            row["image_url"] = html.unescape(m.group(1))
    return row


def main() -> None:
    session = requests.Session()
    print("Holte Vinlager: henter katalog…")
    rows: list[dict] = []
    page = 1
    while True:
        html_page = get(f"{CATALOG}?page={page}", session)
        found = catalog_cards(html_page, page)
        rows.extend(found)
        if 'rel="next"' not in html_page or not found:
            break
        page += 1
        if page > 30:  # sikkerhedsstop
            break
        time.sleep(0.5)

    # dedup før produktside-hent (relaterede blokke kan alligevel snige sig med)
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
        "Holte Vinlager", "stg_holtevinlager_dk", BASE,
        rows, str(OUT),
        extra_notes=(
            f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, "
            f"beskrivelser: {n_desc}/{len(rows)}. "
            "Billeder på www.fotoagent.dk -> TILFØJ i remotePatterns (kræver deploy). "
            "in_stock=TRUE antaget hvor ikke synligt."
        ),
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, med beskrivelse: {n_desc}")


if __name__ == "__main__":
    main()
