#!/usr/bin/env python3
# ============================================================
# optimize_images.py — lokal billed-pipeline for Rom-appen
#
# Hvorfor: Vercel Hobby har kun 5.000 image-transformations/mdr.
# Med 3.700+ produkter overskrides det let, og så fejler ALLE
# billeder. Denne pipeline gør arbejdet selv, lokalt:
#
#   1. Henter alle produkters image_url via Supabase REST
#   2. Downloader hvert billede (lokal cache — re-kørsler er billige)
#   3. Optimerer med Pillow: max 640 px bredde → WebP kvalitet 80
#   4. Uploader til offentlig Supabase Storage-bucket 'product-images'
#   5. Skriver tilbage: image_source_url = original, image_url =
#      Supabase CDN-URL (frontend behøver INGEN ændringer)
#
# Forudsætninger (kør i repo-roden):
#   python3.11 -m pip install --user requests pillow
#   .env.local indeholder NEXT_PUBLIC_SUPABASE_URL og
#   SUPABASE_SERVICE_ROLE_KEY (Supabase → Settings → API)
#   scripts/fusion/image_pipeline_setup_20261212.sql er kørt.
#
# Kørsel:
#   python3.11 scripts/optimize_images.py            # kun nye/uoptimerede
#   python3.11 scripts/optimize_images.py --force   # genoptimer alt
#   python3.11 scripts/optimize_images.py --dry-run  # vis kun, skift intet
# ============================================================

import argparse
import hashlib
import io
import sys
import time
from pathlib import Path

# Python 3.10+-vagt (samme som scrapene)
if sys.version_info < (3, 10):
    print("FEJL: Kræver Python 3.10+ (du kører %d.%d). "
          "Brug Homebrew-Pythonen, fx: python3.11 scripts/optimize_images.py"
          % sys.version_info[:2])
    sys.exit(1)

import requests
from PIL import Image

REPO = Path(__file__).resolve().parents[1]
CACHE = REPO / "scripts" / "optimize_images_cache"
CACHE.mkdir(parents=True, exist_ok=True)

MAX_WIDTH = 640
QUALITY = 80
BUCKET = "product-images"


def load_env():
    """Læs nøgler fra .env.local (kunne ikke committes)."""
    env = {}
    env_file = REPO / ".env.local"
    if not env_file.exists():
        print(f"FEJL: {env_file} findes ikke")
        sys.exit(1)
    for line in env_file.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        env[key.strip()] = value.strip().strip('"').strip("'")
    url = env.get("NEXT_PUBLIC_SUPABASE_URL")
    key = (env.get("SUPABASE_SERVICE_ROLE_KEY")
           or env.get("SUPABASE_SERVICE_KEY")
           or env.get("SERVICE_ROLE_KEY"))
    if not url or not key:
        print("FEJL: NEXT_PUBLIC_SUPABASE_URL og SUPABASE_SERVICE_ROLE_KEY "
              "skal findes i .env.local (service-nøglen: Supabase → Settings → API)")
        sys.exit(1)
    return url.rstrip("/"), key


def fetch_products(base, key):
    """Alle produkter med billed-URL."""
    rows, offset = [], 0
    headers = {"apikey": key, "Authorization": f"Bearer {key}"}
    while True:
        r = requests.get(
            f"{base}/rest/v1/products",
            params={"select": "id,image_url,image_source_url",
                    "image_url": "not.is.null",
                    "limit": 1000, "offset": offset},
            headers=headers, timeout=30)
        r.raise_for_status()
        batch = r.json()
        rows.extend(batch)
        if len(batch) < 1000:
            return rows
        offset += 1000


def download(url, session):
    """Download med lokal cache (hash af URL som filnavn)."""
    h = hashlib.sha1(url.encode()).hexdigest()[:16]
    cached = CACHE / f"{h}.img"
    if cached.exists():
        return cached.read_bytes()
    resp = session.get(url, timeout=30)
    resp.raise_for_status()
    cached.write_bytes(resp.content)
    return resp.content


def optimize(data):
    """Pillow: max 640 px bredde, WebP q80."""
    img = Image.open(io.BytesIO(data))
    img.load()
    if img.mode in ("RGBA", "P", "LA"):
        bg = Image.new("RGB", img.size, (255, 255, 255))
        img_rgba = img.convert("RGBA")
        bg.paste(img_rgba, mask=img_rgba.split()[-1])
        img = bg
    elif img.mode != "RGB":
        img = img.convert("RGB")
    if img.width > MAX_WIDTH:
        height = round(img.height * MAX_WIDTH / img.width)
        img = img.resize((MAX_WIDTH, height), Image.LANCZOS)
    out = io.BytesIO()
    img.save(out, format="WEBP", quality=QUALITY, method=6)
    return out.getvalue()


def upload(base, key, product_id, webp):
    """Upload til Supabase Storage (upsert)."""
    r = requests.put(
        f"{base}/storage/v1/object/{BUCKET}/{product_id}.webp",
        data=webp,
        headers={"apikey": key, "Authorization": f"Bearer {key}",
                 "Content-Type": "image/webp", "x-upsert": "true"},
        timeout=60)
    if r.status_code not in (200, 201):
        raise RuntimeError(f"upload fejlede: {r.status_code} {r.text[:200]}")


def update_product(base, key, product_id, old_url, new_url):
    """image_source_url = original, image_url = CDN-URL."""
    r = requests.patch(
        f"{base}/rest/v1/products",
        params={"id": f"eq.{product_id}"},
        json={"image_source_url": old_url, "image_url": new_url},
        headers={"apikey": key, "Authorization": f"Bearer {key}"},
        timeout=30)
    if r.status_code not in (200, 204):
        raise RuntimeError(f"PATCH fejlede: {r.status_code} {r.text[:200]}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--force", action="store_true",
                        help="genoptimer også allerede optimerede")
    parser.add_argument("--dry-run", action="store_true",
                        help="vis plan, skift intet")
    args = parser.parse_args()

    base, key = load_env()
    products = fetch_products(base, key)
    session = requests.Session()
    session.headers.update({"User-Agent": "romkatalog-billed-pipeline/1.0"})

    todo, failed = [], []
    for p in products:
        url = p["image_url"] or ""
        if url.startswith(f"{base}/storage/"):
            if not args.force:
                continue  # allerede optimeret
        todo.append((p["id"], url))

    print(f"{len(products)} billeder i databasen, {len(todo)} skal optimeres.")
    if args.dry_run:
        for pid, url in todo[:20]:
            print(f"  {pid}  {url[:90]}")
        if len(todo) > 20:
            print(f"  … og {len(todo) - 20} flere")
        return

    ok = 0
    for i, (pid, url) in enumerate(todo, 1):
        try:
            data = download(url, session)
            webp = optimize(data)
            upload(base, key, pid, webp)
            update_product(base, key, pid, url,
                           f"{base}/storage/v1/object/public/{BUCKET}/{pid}.webp")
            ok += 1
        except Exception as e:
            failed.append((pid, url, str(e)[:120]))
        if i % 25 == 0:
            print(f"  … {i}/{len(todo)} ({ok} ok, {len(failed)} fejlet)")
        time.sleep(0.1)

    print(f"\nFÆRDIG: {ok} optimeret, {len(failed)} fejlet.")
    if failed:
        out = CACHE / "fejlede.txt"
        out.write_text("\n".join(f"{pid}\t{url}\t{err}"
                                for pid, url, err in failed))
        print(f"Mislykkede findes i {out} — tjek URLerne (nogle butiksbilleder "
              "kan være døde eller blokerede).")


if __name__ == "__main__":
    main()
