#!/usr/bin/env python3
"""Beskrivelses-backfill: Vordingborg Vinhandel + HJ Hansen Vin (2026-12-21).

Recon (pdp_desc_probe.py) bekræftede PDP-kilder, som importen aldrig fik med:
- Vordingborg: og:description = kompakt faktaliste ("Type - Mørk Rom  Producent
  - Destileria Las Cabras  Land - Panama ... Alder - 8-10år  Alkohol - 54% ...")
- HJ Hansen: indlejret React-JSON har en LANG prosa-beskrivelse
  ("description":"<p>Cartavio Superior fremstilles i Peru, ...") — første
  forekomst med <p> er den lange; den korte marketinglinje ignoreres.

Kører begge butikker, skriver UPDATE-SQL pr. butik:
  scripts/import/vordingborg_desc_backfill.sql
  scripts/import/hjhansen_desc_backfill.sql
UPDATE-vagt: kun links med NULL/≤40 tegn (idempotent). Kald derefter
`npm run generate:descriptions:rerun`.

Kør:  python3.11 scripts/scrape/pdp_desc_backfill.py
"""

import html as html_mod
import json
import re
import sys
import time
from pathlib import Path
from typing import List

import requests

sys.path.insert(0, str(Path(__file__).parent))

HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
IMPORT = Path(__file__).resolve().parents[1] / "import"

TITLE_RE = re.compile(
    r'<h5 class="jet-woo-builder-archive-product-title"><a href="([^"]+)"', re.I
)


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def sq(s: str) -> str:
    return s.replace("'", "''")


def www_variant(url: str) -> str:
    if "://www." in url:
        return url.replace("://www.", "://", 1)
    return url.replace("://", "://www.", 1)


def write_sql(shop: str, updates: List[tuple]) -> None:
    out = IMPORT / f"{shop}_desc_backfill.sql"
    lines = [
        f"-- {shop} beskrivelses-backfill (PDP-kilder, 2026-12-21)",
        f"-- {len(updates)} links opdateres; kør i frisk tab. Idempotent (NULL/≤40-vagt).",
        "BEGIN;",
    ]
    for url, desc in updates:
        lines.append(
            f"UPDATE product_retailer_links SET description = '{sq(desc)}' "
            f"WHERE product_url IN ('{sq(url)}', '{sq(www_variant(url))}') "
            f"AND (description IS NULL OR length(coalesce(description,'')) <= 40);"
        )
    lines.append("COMMIT;")
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"  SQL skrevet: {out} ({len(updates)} UPDATEs)")


# ---------------------------------------------------------------- Vordingborg

def vordingborg_desc(html: str) -> str | None:
    """og:description = faktaliste; normalisér til '. '-separeret fakta."""
    m = re.search(r'<meta property="og:description" content="([^"]*)"', html, re.I)
    if not m:
        return None
    raw = html_mod.unescape(m.group(1))
    # \r\n og 2+ mellemrum adskiller fakta-rækker → ". "
    parts = re.split(r"\r?\n+|\s{2,}", raw)
    parts = [re.sub(r"\s+", " ", p).strip(" -") for p in parts]
    parts = [p for p in parts if p]
    desc = ". ".join(parts)
    return desc if len(desc) >= 40 else None


def run_vordingborg(session: requests.Session) -> None:
    print("### Vordingborg Vinhandel")
    base = "https://vordingborgvinhandel.dk"
    cat = f"{base}/vare-kategori/spiritus/rom/"
    urls: List[str] = []
    for page in range(1, 5):
        try:
            html = get(cat if page == 1 else f"{cat}page/{page}/", session)
        except Exception:
            break
        for m in TITLE_RE.finditer(html):
            if m.group(1) not in urls:
                urls.append(m.group(1))
    print(f"  {len(urls)} produkt-URLs")
    updates = []
    for i, u in enumerate(urls, 1):
        try:
            desc = vordingborg_desc(get(u, session))
        except Exception as e:
            print(f"  FEJL {u}: {e}")
            desc = None
        if desc:
            updates.append((u, desc))
        if i % 10 == 0:
            print(f"  {i}/{len(urls)} — {len(updates)} med beskrivelse")
        time.sleep(0.4)
    print(f"  Med beskrivelse: {len(updates)}/{len(urls)}")
    if updates:
        write_sql("vordingborg", updates)


# ------------------------------------------------------------------ HJ Hansen

def hjhansen_desc(html: str) -> str | None:
    """Første 'description' med <p> i indlejret JSON = lang prosa-beskrivelse."""
    best = None
    for m in re.finditer(
        r'"description"\s*:\s*"((?:[^"\\]|\\.)+)"', html
    ):
        raw = m.group(1)
        if "<p" not in raw:
            continue  # spring den korte marketinglinje over
        try:
            text = json.loads(f'"{raw}"')
        except Exception:
            text = raw.encode().decode("unicode_escape", errors="replace")
        # strip tags, \r\n → mellemrum (lim-ord-fælden), kollaps whitespace
        text = re.sub(r"<[^>]+>", " ", text)
        text = html_mod.unescape(text)
        text = re.sub(r"\s+", " ", text).strip()
        if len(text) >= 40 and (best is None or len(text) > len(best)):
            best = text
    return best


def run_hjhansen(session: requests.Session) -> None:
    print("### HJ Hansen Vin")
    base = "https://www.hjhansen-vin.dk"
    urls: List[str] = []
    for page in (1, 2, 3, 4, 5):
        try:
            html = get(f"{base}/spiritus/rom?page={page}", session)
        except Exception:
            break
        for pat in (
            r'<a[^>]*class="[^"]*ItemLink[^"]*"[^>]*href="([^"]+)"',
            r'<a[^>]*href="([^"]+)"[^>]*class="[^"]*ItemLink',
        ):
            for m in re.finditer(pat, html):
                u = m.group(1)
                if not u.startswith("http"):
                    u = base + u
                if u not in urls:
                    urls.append(u)
    print(f"  {len(urls)} produkt-URLs")
    updates = []
    for i, u in enumerate(urls, 1):
        try:
            desc = hjhansen_desc(get(u, session))
        except Exception as e:
            print(f"  FEJL {u}: {e}")
            desc = None
        if desc:
            updates.append((u, desc))
        if i % 10 == 0:
            print(f"  {i}/{len(urls)} — {len(updates)} med beskrivelse")
        time.sleep(0.4)
    print(f"  Med beskrivelse: {len(updates)}/{len(urls)}")
    if updates:
        write_sql("hjhansen", updates)


def main() -> None:
    session = requests.Session()
    run_vordingborg(session)
    run_hjhansen(session)


if __name__ == "__main__":
    main()
