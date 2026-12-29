#!/usr/bin/env python3
"""Uhrskov Vine (uhrskov-vine.dk) scraper — Magento + Hyvä + Anubis v1.27 PoW.

Quirks (vidensbase):
- Anubis er proof-of-work (IKKE captcha): løs sha256(randomData + str(nonce))
  med 6 foranstillede hex-nuller (~11 s med hashlib).
  1) GET katalogside m. cookie-jar -> <script id="anubis_challenge">
     (randomData, difficulty=6, id).
  2) Løs PoW.
  3) GET /pass-challenge?id=..&response=..&nonce=..&redir=.. m. jarren -> auth-cookie.
  4) Herefter virker almindelig request mod hele sitet.
- Katalog: ?p=1-24, 24 pr. side (566 rom); links i <a class="product-item-link"
  href=...> — attributter på SEPARATE LINJER (brug \\s+ i regex!).
- Priser på produktsider: data-price-amount="..." (også med linjeskift!).
- Beskrivelser: function initDescription() {... full:"..."} (JSON-streng).
- Billeder: <meta property="og:image"\\n content=...> (linjeskift!).
- Lagerstatus er client-renderet -> in_stock=TRUE antaget.
- Volumen sjældent oplyst -> NULL. Navne indeholder land + procent.

Kør:  python3 scripts/scrape/uhrskov.py
Output: scripts/import/uhrskov_import.sql
"""

import hashlib
import json
import re
import sys
import time
from pathlib import Path
from urllib.parse import quote

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import dedupe_rows, is_product_url, to_float, to_volume_cl, to_abv, to_ean, write_import_sql

BASE = "https://www.uhrskov-vine.dk"
CATALOG = "https://www.uhrskov-vine.dk/produkter/spiritus/rom"  # 2026-12: /rom -> 404
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "uhrskov_import.sql"


def solve_anubis(random_data: str, difficulty: int) -> tuple[str, int]:
    target = "0" * difficulty
    nonce = 0
    t0 = time.time()
    while True:
        h = hashlib.sha256((random_data + str(nonce)).encode()).hexdigest()
        if h.startswith(target):
            return h, nonce
        nonce += 1
        if nonce % 2_000_000 == 0:
            print(f"  … PoW: {nonce} nonces ({time.time()-t0:.0f}s)")


def get(session: requests.Session, url: str) -> str:
    r = session.get(url, headers=HEADERS, timeout=60)
    r.raise_for_status()
    return r.text


def ensure_anubis(session: requests.Session, first_html: str) -> None:
    """Løs Anubis-udfordringen, hvis siden indeholder en."""
    m = re.search(r'id="anubis_challenge"', first_html)
    if not m:
        print("  Ingen Anubis-udfordring på første side.")
        return
    m_data = re.search(r'"challenge"\s*:\s*"([^"]+)"', first_html) or re.search(r'randomData["\s:]+([A-Za-z0-9+/=]+)', first_html)
    m_diff = re.search(r'"difficulty"\s*:\s*(\d+)', first_html)
    m_id = re.search(r'"id"\s*:\s*"([^"]+)"', first_html)
    if not (m_data and m_id):
        raise RuntimeError("Anubis-udfordring fundet men kunne ikke parses — inspektér HTML.")
    random_data = m_data.group(1)
    difficulty = int(m_diff.group(1)) if m_diff else 6
    chal_id = m_id.group(1)
    print(f"  Løser Anubis PoW (difficulty={difficulty})…")
    response, nonce = solve_anubis(random_data, difficulty)
    print(f"  Løst: nonce={nonce}")
    pass_url = (
        f"{BASE}/.within.website/x/cmd/anubis/api/pass-challenge"
        f"?id={chal_id}&response={response}&nonce={nonce}"
        f"&redir={quote(CATALOG, safe='')}&elapsedTime=4200"
    )
    r = session.get(pass_url, headers=HEADERS, timeout=30)
    print(f"  pass-challenge: HTTP {r.status_code}")


def catalog_urls(session: requests.Session) -> list[str]:
    urls = []
    for page in range(1, 40):
        html = get(session, f"{CATALOG}?p={page}")
        # attributter på separate linjer -> \s+
        links = re.findall(
            r'<a\s+class="product-item-link"\s+href="([^"]+)"', html
        ) or re.findall(
            r'class="product-item-link"[^>]*\s+href="([^"]+)"', html
        ) or re.findall(
            r'<a[^>]*product-item-link[^>]*>\s*<[^>]*href="([^"]+)"', html
        )
        new = [u for u in links if u not in urls and is_product_url(u)]
        urls.extend(new)
        print(f"  Katalogside {page}: {len(new)} nye links")
        if not new:
            break
        time.sleep(0.5)
    return urls


def main() -> None:
    session = requests.Session()
    print("Uhrskov Vine: første katalogside + Anubis…")
    first = get(session, f"{CATALOG}?p=1")
    ensure_anubis(session, first)

    urls = catalog_urls(session)
    print(f"Fundet {len(urls)} produktsider — henter…")
    rows = []
    for i, url in enumerate(urls, 1):
        try:
            html = get(session, url)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue
        # navn — product-item-link / h1
        m_name = re.search(r'<h1[^>]*class="page-title[^"]*"[^>]*>\s*<span[^>]*>\s*(?:<a[^>]*>\s*)?([^<]+?)\s*(?:</a>)?\s*</span>', html)
        if not m_name:
            m_name = re.search(r"<h1[^>]*>\s*(?:<[^>]+>\s*)*([^<]+?)\s*<", html)
        # pris: data-price-amount (linjeskift-tolerant)
        m_price = re.search(r'data-price-amount\s*=\s*"([\d.,]+)"', html)
        # beskrivelse: initDescription ... full:"..."
        m_desc = re.search(r'full\s*:\s*"((?:[^"\\]|\\.)*)"', html)
        # billede: og:image med linjeskift mellem attributter
        m_img = re.search(r'<meta\s+property="og:image"\s+content="([^"]+)"', html, re.S)
        # 2026-12-29: EAN-forsøg via JSON-LD ("sku"/gtin). to_ean() filtrerer
        # alt der ikke er 8-14 cifre — intet fundet = None (Magento er usikkert).
        m_ean = re.search(r'"sku"\s*:\s*"((?:[^"\\]|\\.)*)"', html) or \
            re.search(r'"gtin(?:13|8)?"\s*:\s*"([0-9]+)"', html)
        name = m_name.group(1).strip() if m_name else None
        if not name:
            continue
        desc = None
        if m_desc:
            try:
                desc = json.loads('"' + m_desc.group(1) + '"')
            except json.JSONDecodeError:
                desc = m_desc.group(1)
        rows.append({
            "name": name,
            "url": url,
            "price_dkk": to_float(m_price.group(1)) if m_price else None,
            "in_stock": True,  # client-renderet lagerstatus -> TRUE antaget
            "volume_cl": to_volume_cl(name),
            "abv": to_abv(name),
            "image_url": m_img.group(1) if m_img else None,
            "description": desc,
            "ean": to_ean(m_ean.group(1)) if m_ean else None,
        })
        if i % 25 == 0:
            print(f"  {i}/{len(urls)}")
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    n_desc = sum(1 for r in rows if r["description"])
    write_import_sql(
        "Uhrskov Vine", "stg_uhrskov_dk", "https://www.uhrskov-vine.dk",
        rows, str(OUT),
        extra_notes=f"Beskrivelser: {n_desc}/{len(rows)}. in_stock=TRUE antaget (client-renderet). \\n erstattet med mellemrum i beskrivelser.",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")


if __name__ == "__main__":
    main()
