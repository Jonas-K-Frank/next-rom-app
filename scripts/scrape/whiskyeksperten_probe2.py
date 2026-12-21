#!/usr/bin/env python3
"""Probe 2: hvor kommer Whiskyeksperten-faktatabellen fra?

Gemmer RÅ HTML fra 2 produktsider i scripts/import/recon/whiskyeksperten/
og printer alle kandidat-spor i terminalen:
  1. AJAX/XHR-endpoints i <script>-tags (url:, fetch(, XMLHttpRequest, .json)
  2. Indlejrede JSON-blokke med produktdata (uanset nøglenavn)
  3. script src= filer (moduler, der kan afholdes for endpoint-navne)
  4. Forekomster af 'Varetype' / 'Ikke koldfiltreret' i rå HTML (escaped?)

Kør:  python3.11 scripts/scrape/whiskyeksperten_probe2.py
Output: filer i scripts/import/recon/whiskyeksperten/ + print i terminalen.
"""

import re
import sys
from pathlib import Path

import requests

BASE = "https://www.whiskyeksperten.dk"
URLS = [
    "https://www.whiskyeksperten.dk/santiago-de-cuba-12-aar.html",
    "https://www.whiskyeksperten.dk/mount-gay-xo-triple-cask-blend-rom.html",
]
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Version/17.4 Safari/605.1.15",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language": "da-DK,da;q=0.9",
}
OUTDIR = Path(__file__).resolve().parents[1] / "import" / "recon" / "whiskyeksperten"


def main() -> None:
    OUTDIR.mkdir(parents=True, exist_ok=True)
    for url in URLS:
        name = url.rsplit("/", 1)[-1].replace(".html", "")
        r = requests.get(url, headers=HEADERS, timeout=30)
        r.raise_for_status()
        html = r.text
        out = OUTDIR / f"{name}.html"
        out.write_text(html, encoding="utf-8")
        print("=" * 70)
        print(url)
        print(f"  HTML-længde: {len(html)}  → gemt: {out}")

        # 1) AJAX/XHR-spøgelse
        print("\n-- AJAX/XHR-kandidater --")
        seen = set()
        for m in re.finditer(
            r"""(?:url|fetch|open)\s*[(:=]\s*["']([^"']{4,160})["']""", html
        ):
            u = m.group(1)
            if any(k in u.lower() for k in ("ajax", "api", ".json", "module", "product", "fact")):
                if u not in seen:
                    seen.add(u)
                    print(f"  {u}")
        if not seen:
            print("  (ingen)")

        # 2) store indlejrede JSON-blokke
        print("\n-- JSON-blokke > 300 tegn --")
        for i, m in enumerate(re.finditer(r"\{.{300,}?\}(?=\s*[<;])", html, re.S)):
            blob = m.group(0)
            keys = re.findall(r'"([a-zA-Z_]{3,30})"\s*:', blob)[:12]
            print(f"  blok {i}: {len(blob)} tegn, nøgler: {keys}")

        # 3) script src-filer
        print("\n-- script src --")
        srcs = []
        for m in re.finditer(r'<script[^>]*src="([^"]+)"', html):
            s = m.group(1)
            if s not in srcs:
                srcs.append(s)
        for s in srcs[:25]:
            print(f"  {s}")

        # 4) er 'Varetype'/'koldfiltreret' i rå HTML i ESCAPET form?
        print("\n-- fakta-markører i rå HTML --")
        for kw in ("Varetype", "varetype", "koldfiltreret", "Koldfiltreret", "Naturlig farve"):
            n = html.count(kw)
            if n:
                idx = html.find(kw)
                print(f"  '{kw}': {n}x, første fund: {html[max(0, idx - 120) : idx + 120]!r}")
        print()


if __name__ == "__main__":
    main()
