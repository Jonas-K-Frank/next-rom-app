#!/usr/bin/env python3
# ============================================================
# fetch_missing_images.py — og:image-henter for produkter uden billede
#
# Baggrund: 114 produkter (stort set alle Supervin-eksklusive)
# har døde eller manglende billed-URLer. Supervin-scraperens
# Algolia-stier (product_image_large) er forældede i butikkens
# media-bibliotek, men produkternes PDP-sider lever — og deres
# og:image er frisk. Dette script:
#
#   1. Finder alle produkter med image_url IS NULL
#   2. Finder deres butiks-link (PDP-URL) via product_retailer_links
#   3. Henter og:image fra PDP'en (attr-orden-tolerant, \s+ imellem)
#   4. Downloader, optimerer og uploader via optimize_images.py's
#      funktioner → Supabase Storage CDN-URL skrives til image_url
#
# Kørsel (efter optimize_images.py's afhængigheder er installeret):
#   python3.11 scripts/fetch_missing_images.py
# ============================================================

import re
import sys
import time
from pathlib import Path

if sys.version_info < (3, 10):
    print("FEJL: Kræver Python 3.10+ — brug fx python3.11 scripts/fetch_missing_images.py")
    sys.exit(1)

import requests
from optimize_images import (load_env, download, optimize, upload,
                              BUCKET)

REPO = Path(__file__).resolve().parents[1]

OG_IMAGE_RES = [
    r'<meta[^>]*property\s*=\s*"og:image"[^>]*content\s*=\s*"([^"]+)"',
    r'<meta[^>]*content\s*=\s*"([^"]+)"[^>]*property\s*=\s*"og:image"',
    r'<meta\s+property\s*=\s*"og:image"\s+content\s*=\s*"([^"]+)"',
]


def fetch_json(base, key, path, params):
    r = requests.get(f"{base}/rest/v1/{path}", params=params,
                     headers={"apikey": key, "Authorization": f"Bearer {key}"},
                     timeout=30)
    r.raise_for_status()
    return r.json()


def main():
    base, key = load_env()

    produkter = fetch_json(base, key, "products",
                            {"select": "id", "image_url": "is.null", "limit": 500})
    if not produkter:
        print("Ingen produkter mangler billede — intet at gøre.")
        return
    ids = [p["id"] for p in produkter]
    print(f"{len(ids)} produkter mangler billede.")

    links = fetch_json(base, key, "product_retailer_links",
                       {"select": "product_id,product_url",
                        "product_id": f"in.({','.join(ids)})"})
    url_pr_id = {}
    for l in links:
        url_pr_id.setdefault(l["product_id"], l["product_url"])

    session = requests.Session()
    # Browser-lignende hoveder: nogle shops (fx Rombo) afviser
    # ikke-browser User-Agents med 429, før overhovedet at rate-limite.
    session.headers.update({
        "User-Agent": ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
                       "AppleWebKit/537.36 (KHTML, like Gecko) "
                       "Chrome/131.0.0.0 Safari/537.36"),
        "Accept": ("text/html,application/xhtml+xml,application/xml;q=0.9,"
                   "image/avif,image/webp,*/*;q=0.8"),
        "Accept-Language": "da-DK,da;q=0.9,en;q=0.8",
    })

    ok, ingen_side, ingen_og, fejl = 0, [], [], []
    for i, pid in enumerate(ids, 1):
        pdp_url = url_pr_id.get(pid)
        if not pdp_url:
            ingen_side.append(pid)
            continue
        try:
            resp = None
            # Retry med voksende pause ved 429 (rate-limit)
            for forsog in range(4):
                resp = session.get(pdp_url, timeout=30)
                if resp.status_code != 429:
                    break
                vent = 20 * (forsog + 1)
                print(f"  429 fra {pdp_url[:60]} — venter {vent}s …")
                time.sleep(vent)
            resp.raise_for_status()
            m = None
            for pat in OG_IMAGE_RES:
                m = re.search(pat, resp.text, re.DOTALL)
                if m:
                    break
            if not m:
                ingen_og.append((pid, pdp_url))
                continue
            img_url = m.group(1)
            data = download(img_url, session)
            webp = optimize(data)
            upload(base, key, pid, webp)
            new_url = f"{base}/storage/v1/object/public/{BUCKET}/{pid}.webp"
            r = requests.patch(
                f"{base}/rest/v1/products",
                params={"id": f"eq.{pid}"},
                json={"image_url": new_url},
                headers={"apikey": key, "Authorization": f"Bearer {key}"},
                timeout=30)
            if r.status_code not in (200, 204):
                raise RuntimeError(f"PATCH: {r.status_code}")
            ok += 1
        except Exception as e:
            fejl.append((pid, pdp_url, str(e)[:120]))
        if i % 10 == 0:
            print(f"  … {i}/{len(ids)} ({ok} ok)")
        time.sleep(0.2)

    print(f"\nFÆRDIG: {ok} fik billede via og:image.")
    if ingen_side:
        print(f"{len(ingen_side)} produkter uden PDP-link (fremvises uden billede).")
    if ingen_og:
        print(f"{len(ingen_og)} PDP'er uden og:image — forhold:")
        for pid, u in ingen_og[:10]:
            print(f"  {pid}  {u[:100]}")
    if fejl:
        out = REPO / "scripts" / "optimize_images_cache" / "og_image_fejlede.txt"
        out.write_text("\n".join(f"{pid}\t{u}\t{e}" for pid, u, e in fejl))
        print(f"{len(fejl)} fejl — detaljer i {out.name}")


if __name__ == "__main__":
    main()
