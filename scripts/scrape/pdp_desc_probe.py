#!/usr/bin/env python3
"""Probe: Hvor ligger der beskrivelsestekst på Vordingborg + HJ Hansen PDP'er?

De to butikker er de eneste tilbageværende med potentielt uudnyttede PDP-kilder:
- Vordingborg (31 links uden beskrivelse — Kort-excerpt var template-støj, PDP aldrig afhørt)
- HJ Hansen (24 links — scraperen satte description=None uden at afhøre PDP'erne)

Gemmer RÅ HTML fra 3 PDP'er pr. butik i scripts/import/recon/<shop>/ og printer
beskrivelses-kandidater i terminalen:
  1. WooCommerce short_description/description (Vordingborg: tabp/panel-markup)
  2. meta description / og:description
  3. JSON-LD Product description
  4. Synlige tekstblokke > 150 tegn (div/section/p)

Kør:  python3.11 scripts/scrape/pdp_desc_probe.py
Output: recon-filer + print. Paste printet tilbage til Vibe.
"""

import html as html_mod
import re
import sys
from pathlib import Path

import requests

sys.path.insert(0, str(Path(__file__).parent))

HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
RECON = Path(__file__).resolve().parents[1] / "import" / "recon"


def get(url: str, session: requests.Session) -> str:
    r = session.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def strip_tags(s: str) -> str:
    return html_mod.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", s))).strip()


def probe_pdp(shop: str, url: str, session: requests.Session) -> None:
    print("=" * 70)
    print(url)
    html = get(url, session)
    out = RECON / shop / (url.rstrip("/").rsplit("/", 1)[-1] + ".html")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(html, encoding="utf-8")
    print(f"  HTML-længde: {len(html)}  → gemt: {out}")

    # 1) meta/og description
    for pat, label in (
        (r'<meta name="description" content="([^"]*)"', "meta description"),
        (r'<meta property="og:description" content="([^"]*)"', "og:description"),
    ):
        m = re.search(pat, html, re.I)
        if m:
            t = strip_tags(m.group(1))
            print(f"  [{label}] ({len(t)} tegn): {t[:250]!r}")

    # 2) JSON-LD Product description
    for m in re.finditer(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>', html, re.S):
        for d in re.finditer(r'"description"\s*:\s*"((?:[^"\\]|\\.){40,2000})"', m.group(1)):
            t = d.group(1).encode().decode("unicode_escape", errors="replace")
            print(f"  [JSON-LD] ({len(t)} tegn): {t[:250]!r}")

    # 3) WooCommerce short_description (tab-panel) — Vordingborg-relevant
    for pat, label in (
        (r'<div[^>]*id="tab-description"[^>]*>(.*?)</div>', "tab-description"),
        (r'class="woocommerce-product-details__short-description[^"]*"[^>]*>(.*?)(?:</div>|<div)', "short-desc"),
        (r'id="tab-short_description[^"]*"[^>]*>(.*?)(?:</div>)', "tab-short"),
    ):
        m = re.search(pat, html, re.S | re.I)
        if m:
            t = strip_tags(m.group(1))
            if len(t) > 40:
                print(f"  [{label}] ({len(t)} tegn): {t[:250]!r}")

    # 4) React/SSR-data (HJH): '"description":"..."' i indlejret JSON
    for m in re.finditer(r'"(?:description|shortDescription|productDescription)"\s*:\s*"((?:[^"\\]|\\.){80,2500})"', html):
        try:
            t = m.group(1).encode().decode("unicode_escape", errors="replace")
        except Exception:
            t = m.group(1)
        print(f"  [embedded JSON] ({len(t)} tegn): {t[:250]!r}")

    # 5) store synlige tekstblokke
    blocks = []
    for m in re.finditer(r"<(?:p|div|section)[^>]*>(.*?)</(?:p|div|section)>", html, re.S | re.I):
        t = strip_tags(m.group(1))
        if 150 < len(t) < 3000 and "cookie" not in t.lower() and "javascript" not in t.lower():
            blocks.append(t)
    if blocks:
        print(f"  {len(blocks)} synlige tekstblokke > 150 tegn; de 3 første:")
        for b in blocks[:3]:
            print(f"    ({len(b)} tegn): {b[:250]!r}")
    print()


def probe_vordingborg(session: requests.Session) -> None:
    print("### VORDINGBORG — katalog → 3 PDP'er")
    base = "https://vordingborgvinhandel.dk"
    cat = f"{base}/vare-kategori/spiritus/rom/"
    urls = []
    for page in range(1, 5):
        try:
            html = get(cat if page == 1 else f"{cat}page/{page}/", session)
        except Exception:
            break
        for m in re.finditer(
            r'<h5 class="jet-woo-builder-archive-product-title"><a href="([^"]+)"', html
        ):
            u = m.group(1)
            if u not in urls:
                urls.append(u)
    print(f"  {len(urls)} produkt-URLs fundet")
    for u in urls[:3]:
        probe_pdp("vordingborg", u, session)


def probe_hjhansen(session: requests.Session) -> None:
    print("### HJ HANSEN — katalog → 3 PDP'er")
    base = "https://www.hjhansen-vin.dk"
    urls = []
    for page in (1, 2, 3):
        try:
            html = get(f"{base}/spiritus/rom?page={page}", session)
        except Exception:
            break
        for m in re.finditer(
            r'<a[^>]*class="[^"]*ItemLink[^"]*"[^>]*href="([^"]+)"', html
        ):
            u = m.group(1)
            if not u.startswith("http"):
                u = base + u
            if u not in urls:
                urls.append(u)
        for m in re.finditer(
            r'<a[^>]*href="([^"]+)"[^>]*class="[^"]*ItemLink', html
        ):
            u = m.group(1)
            if not u.startswith("http"):
                u = base + u
            if u not in urls:
                urls.append(u)
    print(f"  {len(urls)} produkt-URLs fundet")
    for u in urls[:3]:
        probe_pdp("hjhansen", u, session)


def main() -> None:
    session = requests.Session()
    probe_vordingborg(session)
    probe_hjhansen(session)


if __name__ == "__main__":
    main()
