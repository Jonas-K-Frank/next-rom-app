#!/usr/bin/env python3
"""Probe: findes Whiskyeksperten-beskrivelser i rå HTML (JSON/meta/structured data)?

Henter 3 produktsider fra kataloget og leder efter:
  1. JSON-nøgler med "description" (Prestashop embedder ofte produkt-JSON)
  2. meta name="description" / property="og:description"
  3. itemprop="description" / application/ld+json blocks
  4. Synlige tekstblokke > 200 tegn

Kør:  python3 scripts/scrape/whiskyeksperten_probe.py
Output: print i terminalen — paste tilbage til Vibe.
"""

import json
import re
import sys
from pathlib import Path

import requests

BASE = "https://whiskyeksperten.dk"
CATALOG = "https://whiskyeksperten.dk/rom"
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}


def get(url: str) -> str:
    r = requests.get(url, headers=HEADERS, timeout=30)
    r.raise_for_status()
    return r.text


def main() -> None:
    print("Henter katalogside p=1 ...")
    catalog = get(f"{CATALOG}?p=1")
    # produkt-URLs: absolutte links til produkt-sider
    urls = []
    for m in re.finditer(r'href="(https://whiskyeksperten\.dk/rom/[^"#?]+)"', catalog):
        u = m.group(1)
        if u not in urls:
            urls.append(u)
    if not urls:
        # prøv relative
        for m in re.finditer(r'href="(/rom/[a-z0-9\-]+)"', catalog):
            u = BASE + m.group(1)
            if u not in urls:
                urls.append(u)
    print(f"Fandt {len(urls)} unikke produkt-URLs; tester de 3 første:\n")

    for url in urls[:3]:
        print("=" * 70)
        print(url)
        html = get(url)
        print(f"  HTML-længde: {len(html)} tegn")

        # 1) JSON-nøgler med description
        for m in re.finditer(r'"(description(?:_short|_html)?)"\s*:\s*"([^"]{40,600})"', html):
            print(f"  JSON '{m.group(1)}': {m.group(2)[:200]!r}")

        # 2) meta description / og:description
        for m in re.finditer(
            r'<meta[^>]+(?:name|property)="(description|og:description)"[^>]+content="([^"]{40,600})"', html
        ):
            print(f"  META {m.group(1)}: {m.group(2)[:200]!r}")

        # 3) ld+json blocks
        for m in re.finditer(
            r'<script type="application/ld\+json">(.*?)</script>', html, re.S
        ):
            try:
                data = json.loads(m.group(1))
                d = data.get("description") if isinstance(data, dict) else None
                if d and len(d) > 40:
                    print(f"  LD+JSON description: {d[:200]!r}")
            except Exception:
                pass

        # 4) itemprop description
        for m in re.finditer(
            r'itemprop="description"[^>]*>([^<]{40,600})<', html, re.S
        ):
            print(f"  ITEMPROP: {m.group(1)[:200].strip()!r}")

        # 5) store tekstblokke (product-description-lignende divs)
        for m in re.finditer(
            r'class="[^"]*(?:product-description|description|tab-content)[^"]*"[^>]*>(.*?)</div>',
            html,
            re.S,
        ):
            text = re.sub(r"<[^>]+>", " ", m.group(1))
            text = re.sub(r"\s+", " ", text).strip()
            if len(text) > 120:
                print(f"  TEKSTBLOK: {text[:250]!r}")
                break

        print()

    print("Probe færdig. Paste dette output tilbage.")


if __name__ == "__main__":
    main()
