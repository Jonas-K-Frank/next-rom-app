#!/usr/bin/env python3
"""Whiskyeksperten.dk beskrivelses-backfill — faktatabeller som pipeline-kilder.

Whiskyeksperten har INGEN prosa-beskrivelser, men en struktureret faktatabel
pr. produktside (Varetype, Destilleri/mærke, Land, Alder, Ikke koldfiltreret,
Naturlig farve). Denne scraper:

1. Crawler kataloget /rom p=1-12 (samme mønster som whiskyeksperten.py)
2. Henter hver produktside og leder efter faktatabellen (table th/td, dl dt/dd
   eller indlejret JSON) i den RÅ HTML
3. Bygger en kompakt fakta-kilde pr. produkt (fx
   "Varetype: Mørk. Mærke: Santiago de Cuba. Land: Cuba. Alder: 12 år.
    Ikke koldfiltreret: nej. Naturlig farve: nej.")
4. Skriver UPDATE-SQL mod product_retailer_links.product_url

Hvis tabellen er JS-renderet (ikke i rå HTML), rapporterer scriptet 0 fund
og skriver ingen SQL — så er den ærlige konklusion, at de 443 produkter skal
have beskrivelser fra andre butikker eller stå som NULL.

Kør:  python3 scripts/scrape/whiskyeksperten_backfill.py
Output: scripts/import/whiskyeksperten_backfill.sql
"""

import re
import sys
import time
from pathlib import Path
from typing import List, Tuple

import requests

sys.path.insert(0, str(Path(__file__).parent))

BASE = "https://www.whiskyeksperten.dk"
CATALOG = "https://whiskyeksperten.dk/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "whiskyeksperten_backfill.sql"

# Rækker vi medtager som kilde-fakta ("Id" og lignende udelades)
WANTED_KEYS = {
    "varetype", "destilleri", "mærke", "maerke", "land", "alder",
    "ikke koldfiltreret", "koldfiltreret", "naturlig farve", "region",
    "aftapper",
    "fad", "modning", "råvare", "ravarer", "alkohol", "volumen", "ide",
}
# Rækker vi ALDRIG medtager
SKIP_KEYS = {"id", "varenummer", "sku", "ean", "stregkode"}


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def sq(s: str) -> str:
    return s.replace("'", "''")


def www_variant(url: str) -> str:
    """www-blanding (kendt Whiskyeksperten-fælle): DB-links findes i begge former."""
    if "://www." in url:
        return url.replace("://www.", "://", 1)
    return url.replace("://", "://www.", 1)


def extract_fact_rows(html: str) -> List[Tuple[str, str]]:
    """Find nøgle/værdi-rækker i rå HTML: th/td, dt/dd eller JSON."""
    rows: list[tuple[str, str]] = []
    seen = set()

    def add(key: str, value: str) -> None:
        key = re.sub(r"\s+", " ", key).strip().rstrip(":")
        value = re.sub(r"<[^>]+>", " ", value)
        value = re.sub(r"\s+", " ", value).strip()
        if not key or not value:
            return
        lk = key.lower()
        if lk in SKIP_KEYS or (key, value) in seen:
            return
        if WANTED_KEYS.intersection(lk.split(" / ")[0].split()) or any(
            k in lk for k in WANTED_KEYS
        ):
            seen.add((key, value))
            rows.append((key, value))

    # product_meta-blok (2026-12-21, verificeret i recon/whiskyeksperten/):
    # <div id="product_meta"><ul><li>Varetype<br><a ...>Mørk</a></li>...
    # VÆRDI hentes fra anker-/span-TEKSTEN, ikke href — og kun inden for
    # blokken, så filter-links fra menuen (varetype=... i href) ikke støjer ind.
    m_meta = re.search(
        r'<div id="product_meta">.*?<ul>(.*?)</ul>', html, re.S | re.I
    )
    if m_meta:
        for m in re.finditer(r"<li>(.*?)</li>", m_meta.group(1), re.S | re.I):
            parts = re.split(r"<br\s*/?>", m.group(1), maxsplit=1)
            if len(parts) == 2:
                add(parts[0], parts[1])

    # table: <th>Nøgle</th><td>Værdi</td>
    for m in re.finditer(r"<th[^>]*>(.*?)</th>\s*<td[^>]*>(.*?)</td>", html, re.S | re.I):
        add(m.group(1), m.group(2))
    # dt/dd
    for m in re.finditer(r"<dt[^>]*>(.*?)</dt>\s*<dd[^>]*>(.*?)</dd>", html, re.S | re.I):
        add(m.group(1), m.group(2))
    # indlejret JSON med "Varetype"-agtige nøgler
    for m in re.finditer(r'"([A-ZÆØÅ][\w æøåÆØÅ/]{2,30})"\s*:\s*"([^"]{1,120})"', html):
        add(m.group(1), m.group(2))
    return rows


def main() -> None:
    session = requests.Session()

    # 1) Find produkt-URLs — samme kort-logik som whiskyeksperten.py
    urls: List[str] = []
    page = 1
    empty = 0
    while page <= 12 and empty < 2:
        html = get(f"{CATALOG}?p={page}", session)
        cards = re.split(r'class="[^"]*\bproduct\b[^"]*"', html)[1:]
        found = 0
        for card in cards:
            m_href = re.search(r'href="([^"]+)"', card)
            if not m_href:
                continue
            url = m_href.group(1)
            if not url.startswith("http"):
                url = BASE + url
            # JS-template-spøgelse filtreres
            if "+e.link_rewrite+" in url or "{" in url:
                continue
            url = url.rstrip("/")
            # NYT (2026-12): produkter ligger fladt med .html-suffiks,
            # fx /mount-gay-xo-triple-cask-blend-rom.html — ikke /rom/...
            if url not in urls and (".html" in url or "/rom/" in url):
                urls.append(url)
                found += 1
        print(f"  Side {page}: {found} produkter")
        empty = empty + 1 if found == 0 else 0
        page += 1
        time.sleep(0.5)
    print(f"Unikke produkt-URLs: {len(urls)}")

    # 2) Hent hver produktside og udtræk faktatabel
    updates: list[str] = []
    no_table: list[str] = []
    for i, url in enumerate(urls, 1):
        try:
            html = get(url, session)
        except Exception as e:
            print(f"  FEJL {url}: {e}")
            continue
        rows = extract_fact_rows(html)
        if rows:
            desc = ". ".join(f"{k}: {v}" for k, v in rows)
            desc = re.sub(r"\s+", " ", desc).strip()
            if len(desc) >= 40:
                updates.append((url, desc))
            else:
                no_table.append(url)
        else:
            no_table.append(url)
        if i % 50 == 0:
            print(f"  {i}/{len(urls)} behandlet — {len(updates)} med faktatabel")
        time.sleep(0.4)  # høflighedspause (samme som hovedscraper)

    print(f"\nMed faktatabel: {len(updates)}")
    print(f"Uden (JS-renderet eller tom): {len(no_table)}")
    if no_table[:5]:
        print("Eksempler uden tabel:")
        for u in no_table[:5]:
            print(f"  {u}")

    # 3) Skriv UPDATE-SQL
    if updates:
        lines = [
            "-- Whiskyeksperten beskrivelses-backfill (faktatabeller)",
            f"-- {len(updates)} links opdateres; kør i frisk tab.",
            "BEGIN;",
        ]
        for url, desc in updates:
            lines.append(
                f"UPDATE product_retailer_links SET description = '{sq(desc)}' "
                f"WHERE product_url IN ('{sq(url)}', '{sq(www_variant(url))}') "
                f"AND (description IS NULL OR length(coalesce(description,'')) <= 40);"
            )
        lines.append("COMMIT;")
        OUT.parent.mkdir(parents=True, exist_ok=True)
        OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"\nSQL skrevet: {OUT}")
        print("Kør den i Supabase (frisk tab!), og kør derefter:")
        print("  npm run generate:descriptions:rerun")
    else:
        print("\nIngen faktatabeller i rå HTML — tabellen er JS-renderet.")
        print("Konklusion: beskrivelser kræver browser-rendering (Playwright) eller")
        print("kilder fra andre butikker. De 443 produkter står som NULL indtil videre.")


if __name__ == "__main__":
    main()
