#!/usr/bin/env python3
"""Barlife.dk scraper — Anubis PoW + ukendt markup (VERIFICÉR PÅ MAC).

Rekognoscering 2026-12-06:
- barlife.dk er beskyttet af ANUBIS (samme anti-bot som Uhrskov Vine, se
  uhrskov.py og vidensbasen): proof-of-work, sha256(randomData + nonce) med
  difficulty=6 hex-nuller (~11 s). Løsningen er genanvendt 1:1 herfra.
- Katalog: /rom/ (~33 rom iflg. rekognoscering, server-renderede priser).
- MARKUP ER IKKE REKOGNOSCERET ENDNU (Anubis spærrede udsigten) — katalogets
  link-mønster og produktside-felter skal verificeres på Mac'en ved første
  kørsel. Scriptet har fallbacks på hvert felt og et tydeligt sanity-print;
  0 rækker eller 0 priser = seprint HTML og justér regex.

Kør:  python3.11 scripts/scrape/barlife.py   (kræver Python 3.10+)
Output: scripts/import/barlife_import.sql
"""

import hashlib
import html as html_mod
import json
import re
import sys
import time
from pathlib import Path
from urllib.parse import quote

import requests

sys.path.insert(0, str(Path(__file__).parent))
from common import coerce_stock, dedupe_rows, is_product_url, to_abv, to_float, to_volume_cl, write_import_sql

BASE = "https://www.barlife.dk"  # NB: www (non-www redirecter; /rom/ = 404!)
# Kategoritræ (verificeret via forsidens navigation 2026-12-06):
# /drikkevarer/spiritus/rom-sukkerorsspiritus/{rom,hvid-rom,sukkerorsspiritus}.html
# 'sukkerorsspiritus' er paraply inkl. cachaça (medtaget jf. butiksskik-aftalen).
# 'rom-drinkspakker' (flasker+sodavand) og 'romglas' er IKKE produkter.
COLLECTIONS = (
    "https://www.barlife.dk/drikkevarer/spiritus/rom-sukkerorsspiritus/rom.html",
    "https://www.barlife.dk/drikkevarer/spiritus/rom-sukkerorsspiritus/hvid-rom.html",
    "https://www.barlife.dk/drikkevarer/spiritus/rom-sukkerorsspiritus/sukkerorsspiritus.html",
)
HEADERS = {"User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"}
OUT = Path(__file__).resolve().parents[1] / "import" / "barlife_import.sql"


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


def ensure_anubis(session: requests.Session, first_html: str, redir_url: str) -> bool:
    """Løs Anubis-udfordring (uhrskov.py-mønster). Returnerer True hvis løst."""
    if 'id="anubis_challenge"' not in first_html:
        print("  Ingen Anubis-udfordring på første side.")
        return False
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
        f"&redir={quote(redir_url, safe='')}&elapsedTime=4200"
    )
    r = session.get(pass_url, headers=HEADERS, timeout=30)
    print(f"  pass-challenge: HTTP {r.status_code}")
    return True


def strip_tags(fragment: str | None) -> str:
    if not fragment:
        return ""
    text = re.sub(r"<[^>]+>", " ", fragment)
    text = html_mod.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


def jsonld_products(html_text: str) -> list[dict]:
    out = []
    for m in re.finditer(r'<script[^>]*type="application/ld\+json"[^>]*>(.*?)</script>', html_text, re.S):
        try:
            data = json.loads(m.group(1))
        except json.JSONDecodeError:
            continue
        items = data if isinstance(data, list) else [data]
        for item in items:
            if not isinstance(item, dict):
                continue
            if item.get("@type") in ("Product", ["Product"]):
                out.append(item)
            for sub in item.get("@graph", []) if isinstance(item.get("@graph"), list) else []:
                if isinstance(sub, dict) and sub.get("@type") in ("Product", ["Product"]):
                    out.append(sub)
    return out


def catalog_urls(session: requests.Session) -> list[str]:
    """Magento: kategorisider (?p=N-paginering), produktlinks = .html-URLs
    der IKKE er kendte kategorisider/navigation. VERIFICÉR ved første kørsel."""
    urls: list[str] = []
    for coll in COLLECTIONS:
        page = 1
        while True:
            page_url = coll if page == 1 else f"{coll}?p={page}"
            try:
                html_text = get(session, page_url)
            except requests.HTTPError:
                if page > 1:
                    break  # paginering slut
                raise
            # Magento produkt-kort: <a ...product-item-link... href="...">
            # (attribut-rækkefølge varierer, linjeskift tolerated — Uhrskov-lærdom;
            # verificeret 2026-12-06: 26 kort på side 1. Mega-menu-links til
            # andre kategoriers produkter er IKKE product-item-link -> udeladt.)
            tag_bodies = re.findall(r'<a\b([^>]*?product-item-link[^>]*?)>', html_text, re.S)
            links = []
            for body in tag_bodies:
                m_href = re.search(r'href="([^"]+)"', body)
                if m_href:
                    u = m_href.group(1)
                    if u.startswith("/"):
                        u = BASE + u
                    links.append(u)
            # NB: ingen kategorivejs-eksklusion — Magento-produkt-URLs følger
            # OFTE kategoritræet; product-item-link + JSON-LD krav er filter nok.
            exclude = (
                "drinkspakker", "romglas",
            )
            new = [
                u for u in dict.fromkeys(links)
                if u not in urls and is_product_url(u)
                and not any(part in u for part in exclude)
            ]
            urls.extend(new)
            print(f"  {coll.rsplit('/', 1)[-1]} side {page}: {len(new)} nye links")
            if not new:
                break
            page += 1
            time.sleep(0.5)
    return urls


def barlife_volume(name: str) -> float | None:
    """Barlife skriver 'FL 70' (flaske 70 cl) og 'Fl 70' — fanger det
    udover common.to_volume_cl (129/197 manglede volumen i første kørsel)."""
    v = to_volume_cl(name)
    if v is None:
        m = re.search(r"\bF[LlIi][.\s]*(\d{1,4})\b", name)
        if m:
            v = float(m.group(1))
    return v


def main() -> None:
    session = requests.Session()
    first_coll = COLLECTIONS[0]
    print(f"Barlife.dk: første katalogside + Anubis…")
    first = get(session, first_coll)
    ensure_anubis(session, first, first_coll)
    # Efter PoW: re-hent katalog (auth-cookie er nu i sessionen)
    urls = catalog_urls(session)
    print(f"Fundet {len(urls)} kandidat-URLs — henter…")
    rows = []
    for i, url in enumerate(urls, 1):
        try:
            html_text = get(session, url)
        except Exception as e:
            print(f"  ! {url}: {e}")
            continue

        prods = jsonld_products(html_text)
        if not prods:
            # Ikke-produktside (kategori/navigation) — spring over, men tæl op
            continue
        p = prods[0]
        offers = p.get("offers") or {}
        if isinstance(offers, list):
            offers = offers[0] if offers else {}

        name = (p.get("name") or "").strip()
        if not name:
            m_name = re.search(r"<h1[^>]*>(.*?)</h1>", html_text, re.S)
            name = strip_tags(m_name.group(1)) if m_name else ""
        if not name:
            continue

        price = to_float(str(offers.get("price", "")))
        if price is None:
            m_price = re.search(r'itemprop="price"[^>]*content="([\d.,]+)"', html_text)
            if not m_price:
                m_price = re.search(r'(\d[\d.,]*)\s*kr', html_text)
            price = to_float(m_price.group(1)) if m_price else None

        avail = str(offers.get("availability", ""))
        if "instock" in avail.lower():
            in_stock = True
        elif "outofstock" in avail.lower():
            in_stock = False
        else:
            m_stock = re.search(r"(Ikke på lager|På lager|Udsolgt)", html_text)
            in_stock = coerce_stock(m_stock.group(1)) if m_stock else True

        image = p.get("image")
        if isinstance(image, dict):
            image_src = image.get("url") or image.get("contentUrl")
        elif isinstance(image, str):
            image_src = image
        else:
            image_src = None
        if not image_src:
            m_img = re.search(r'<meta[^>]*property="og:image"[^>]*content="([^"]+)"', html_text)
            image_src = m_img.group(1) if m_img else None
        # JSON-LD/HTML kan indeholde HTML-escapet ampersand (&amp; -> &)
        if image_src:
            image_src = html_mod.unescape(image_src)

        rows.append({
            "name": name,
            "url": p.get("url") or url,
            "price_dkk": price,
            "in_stock": bool(in_stock),
            "volume_cl": barlife_volume(name),
            "abv": to_abv(name),
            "image_url": image_src,
            "description": strip_tags(p.get("description")) or None,
        })
        if i % 25 == 0:
            print(f"  {i}/{len(urls)}")
        time.sleep(0.3)

    rows = dedupe_rows(rows)
    n_vol = sum(1 for r in rows if r["volume_cl"] is None)
    n_abv = sum(1 for r in rows if r["abv"] is None)
    n_img = sum(1 for r in rows if not r["image_url"])
    n_price = sum(1 for r in rows if r["price_dkk"] is None)
    write_import_sql(
        "Barlife", "stg_barlife_dk", "https://barlife.dk",
        rows, str(OUT),
        extra_notes="Anubis PoW (uhrskov-metoden). MARKUP IKKE VERIFICERET — tjek "
                    "sanity-print og evt. billededomæne mod levende DB før push!",
    )
    print(f"\nFærdig: {len(rows)} rækker -> {OUT}")
    print(f"  Uden volumen: {n_vol}, uden ABV: {n_abv}, uden billede: {n_img}, uden pris: {n_price}")
    if rows:
        prices = [r["price_dkk"] for r in rows if r["price_dkk"] is not None]
        if prices:
            print(f"  Prisspænd: {min(prices):.2f} - {max(prices):.2f} kr.")


if __name__ == "__main__":
    main()
