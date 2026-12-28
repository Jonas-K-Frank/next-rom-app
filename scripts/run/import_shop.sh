#!/usr/bin/env bash
# import_shop.sh: importer én butiks staging-fil via psql — uden Supabase SQL-editoren.
#
# Eliminerer editor-faldgruberne: glemte tabs, gamle filversioner, fil-split
# (psql håndterer 1,4 MB-filer direkte) og halve kørsler. Kører HELE filen
# (staging + import_shop-kald) som ÉN transaktion: fejl = fuld rollback.
#
# Forudsætninger:
#   brew install libpq
#   export DATABASE_URL='postgresql://postgres.<ref>:<DB-PASSWORD>@<host>:5432/postgres'
#   (Supabase Dashboard -> Connect -> "Session pooler". Samme konvention som
#   scripts/pg_dump_full.sh. Kopiér ALDRIG URLen ind i en chat eller fil i git.)
#
# Kørsel:
#   bash scripts/run/import_shop.sh <butik>        fx: juuls, whiskyeksperten, dahls
#   bash scripts/run/import_shop.sh <butik> --dry-run   (kun pre-checks, ingen DB)
#
# Pre-checks FØR nogen DB berøres (levereglerne fra Supervin/Bergs-incidenterne):
#   1. Filen findes
#   2. grep-antal INSERTs matcher filens header-rækketal ("- N rom")
#   3. import_shop-kaldet kan parses fra "-- Koer:"-linjen
# Efter kørsel vises: staging-sammenfatning, prishistogram pr. dag for butikken,
# link/pris-tal og stale-links (URLer der ikke findes i aktuel staging).

set -euo pipefail

DRY_RUN=0
FORCE=0
for a in "${@:2}"; do
  case "$a" in
    --dry-run) DRY_RUN=1 ;;
    --force)   FORCE=1 ;;
  esac
done

if [[ $# -lt 1 ]]; then
  echo "Brug: bash scripts/run/import_shop.sh <butik> [--dry-run] [--force]" >&2
  echo "Butik = filnavn uden _import.sql, fx 'juuls' -> scripts/import/juuls_import.sql" >&2
  exit 1
fi

SHOP="$1"

# Roden findes deterministisk fra scriptets egen sti (ingen 'cd ..'-afhængighed).
case "$0" in
  /*) SELF="$0" ;;
  *)  SELF="$PWD/$0" ;;
esac
ROOT="${SELF%/scripts/run/*.sh}"
if [[ "$ROOT" == "$SELF" ]]; then
  echo "FEJL: kunne ikke bestemme repo-roden fra $SELF" >&2
  exit 1
fi
cd "$ROOT"
FILE="scripts/import/${SHOP}_import.sql"

if [[ ! -f "$FILE" ]]; then
  echo "FEJL: $FILE findes ikke. Tilgængelige butikker:" >&2
  ls scripts/import/*_import.sql 2>/dev/null | sed 's|scripts/import/||; s|_import.sql||; s/^/  /' >&2
  exit 1
fi

# --- Pre-check 1+2: header-rækketal vs. faktisk INSERT-antal -------------------
EXPECTED="$(sed -n '1s/.* - \([0-9][0-9]*\) rom.*/\1/p' "$FILE")"
ACTUAL="$(grep -c '^INSERT INTO' "$FILE" || true)"
if [[ "$ACTUAL" != "$EXPECTED" ]]; then
  echo "FEJL (pre-check): header siger $EXPECTED rækker, filen indeholder $ACTUAL INSERTs." >&2
  echo "  Filen er sandsynligvis en gammel eller ufuldstændig version — genkør scraperen." >&2
  exit 1
fi

# --- Pre-check 3: parse import_shop-kaldet fra -- Koer:-linjen -----------------
KOER="$(grep -m1 '^-- Koer:' "$FILE" || true)"
PARAMS="$(sed -n "s/^-- Koer:.*import_shop('\([^']*\)', '\([^']*\)', '\([^']*\)', '\([^']*\)').*/\1|\2|\3|\4/p" <<<"$KOER")"
if [[ -z "$PARAMS" ]]; then
  echo "FEJL (pre-check): kunne ikke parse import_shop-parametre fra:" >&2
  echo "  $KOER" >&2
  exit 1
fi
IFS='|' read -r RETAILER RETAILER_URL STAGING CATEGORY <<<"$PARAMS"

echo "== $RETAILER ($FILE)"
echo "   Rækker: $ACTUAL | staging: $STAGING | kategori: $CATEGORY"

# --- Pre-check 4: filens alder (LEVEREGEL 2026-12-28: genimport af gamle
#     filer genskaber fusions-tabere og slettede ikke-produkter!). ---------
FILE_DATE="$(grep -m1 'scraped_at' "$FILE" | sed 's/.*scraped_at \([0-9-]\{10\}\).*/\1/')"
CUTOFF="${ROMKAT_CUTOFF:-$(date -v-40d +%Y-%m-%d 2>/dev/null || date -ud "@$(( $(date +%s) - 40*24*3600 ))" +%Y-%m-%d 2>/dev/null || echo 0000-00-00)}"
if [[ -z "$FILE_DATE" ]]; then
  echo "ADVARSEL: kunne ikke læse scraped_at-dato fra filens header." >&2
elif [[ "$FILE_DATE" < "$CUTOFF" && $FORCE -eq 0 ]]; then
  echo "FEJL: filen er fra $FILE_DATE (over 40 dage gammel; cutoff $CUTOFF)." >&2
  echo "  Gamle filer er genereret FØR fusionsrunder/rydninger — genimport" >&2
  echo "  genskaber fusionerede tabere og slettede ikke-produkter." >&2
  echo "  Brug --force KUN bevidst (fx gen-import inden for samme runde)." >&2
  exit 1
else
  echo "   Fil-dato: $FILE_DATE"
fi

if [[ $DRY_RUN -eq 1 ]]; then
  echo "   DRY-RUN OK — alle pre-checks grønne, ingen database berørt."
  exit 0
fi

# --- Database-forbindelse ------------------------------------------------------
# Forbindelse: enten DATABASE_URL (URI) ELLER PG*-miljøvariabler
# (PGHOST/PGPORT/PGUSER/PGDATABASE/PGPASSWORD — læses nativt af psql,
# ingen percent-encoding af adgangskoden nødvendig).
CONN=()
if [[ -n "${DATABASE_URL:-}" ]]; then
  CONN=("$DATABASE_URL")
elif [[ -z "${PGHOST:-}" || -z "${PGUSER:-}" ]]; then
  echo "FEJL: Mangler forbindelsesinfo. Sæt enten DATABASE_URL (URI) eller" >&2
  echo "      export PGHOST=aws-1-eu-west-1.pooler.supabase.com" >&2
  echo "      export PGPORT=5432" >&2
  echo "      export PGUSER=postgres.<projekt-ref>" >&2
  echo "      export PGDATABASE=postgres" >&2
  echo "      export PGPASSWORD=<adgangskode>  # fx via 'read -s PGPASSWORD'" >&2
  exit 1
fi
PSQL="$(command -v psql 2>/dev/null || true)"
if [[ -z "$PSQL" ]]; then
  for p in /opt/homebrew/opt/libpq/bin/psql /usr/local/opt/libpq/bin/psql; do
    [[ -x "$p" ]] && PSQL="$p" && break
  done
fi
if [[ -z "$PSQL" ]]; then
  echo "FEJL: psql ikke fundet. Kør: brew install libpq (eller brew --prefix for at se prefix)" >&2
  exit 1
fi

# --- Sikkerhedstjek: import_shop v2 er installeret (leveregel 2026-12-05) -------
# -w: forbyd password-prompt (hæng aldrig stille) — PGCONNECT_TIMEOUT: max 15 s.
echo "   Tjekker import_shop-version..."
V2_RAW="$(PGCONNECT_TIMEOUT=15 "$PSQL" "${CONN[@]}" -w -Atc "SELECT prosrc LIKE '%l.product_url <> d.url%' FROM pg_proc WHERE proname='import_shop'" 2>&1)" || true
if [[ "$V2_RAW" == "t" ]]; then
  echo "   import_shop v2 bekræftet ✅"
elif [[ "$V2_RAW" == "f" || -z "$V2_RAW" ]]; then
  echo "ADVARSEL: import_shop i databasen er muligvis ikke v2 (svaret var: '$V2_RAW')."
  echo "          Geninstallér ALDRIG v1 — tjek scripts/import/import_shop_v2.sql."
  echo "          Fortsætter om 5 sekunder (Ctrl-C for at afbryde)..."
  sleep 5
else
  echo "FEJL: kunne ikke forbinde til databasen:" >&2
  echo "  $V2_RAW" >&2
  echo "  Tjek DATABASE_URL (Session pooler-URI med adgangskode) og prøv igen." >&2
  exit 1
fi

# --- Kør HELE filen som én transaktion -----------------------------------------
echo "   Kører filen som én transaktion (fejl = fuld rollback)..."
if ! PGCONNECT_TIMEOUT=15 "$PSQL" "${CONN[@]}" -w -v ON_ERROR_STOP=1 --single-transaction -f "$FILE"; then
  echo "FEJL: importen fejlede og er RULLET TILBAKE. Databasen er uændret." >&2
  exit 1
fi

# --- Kontrol 1: staging-sammenfatning (uafhængig af filens egen query) ----------
echo
echo "--- Staging ($STAGING): total / lager / udsolgt / uden volumen / uden ABV / prisspænd"
"$PSQL" "${CONN[@]}" -w -Atc "
SELECT count(*) || ' / ' ||
       count(*) FILTER (WHERE in_stock) || ' / ' ||
       count(*) FILTER (WHERE NOT in_stock) || ' / ' ||
       count(*) FILTER (WHERE volume_cl IS NULL) || ' / ' ||
       count(*) FILTER (WHERE abv IS NULL) || ' / ' ||
       COALESCE(min(price_dkk),0) || '-' || COALESCE(max(price_dkk),0) || ' kr.'
FROM $STAGING;"

# --- Kontrol 2: prishistogram pr. dag for butikken (dater nye runder sig) ------
echo "--- Pris-histogram for '$RETAILER' (dater = importrunder, +1 pr. runde):"
"$PSQL" "${CONN[@]}" -w -Atc "
SELECT to_char(dag, 'YYYY-MM-DD') || ': ' || n
FROM (
  SELECT date_trunc('day', p.scraped_at) AS dag, count(*) AS n
  FROM prices p
  JOIN product_retailer_links l ON l.id = p.link_id
  JOIN retailers r ON r.id = l.retailer_id
  WHERE r.name = '$RETAILER'
  GROUP BY 1
) t
ORDER BY dag;"

# --- Kontrol 3: links og priser for butikken ------------------------------------
echo "--- Links og priser for '$RETAILER':"
"$PSQL" "${CONN[@]}" -w -Atc "
SELECT 'links: ' || count(DISTINCT l.id) || ' | priser: ' || count(p.id)
FROM product_retailer_links l
JOIN retailers r ON r.id = l.retailer_id
LEFT JOIN prices p ON p.link_id = l.id
WHERE r.name = '$RETAILER';"

# --- Kontrol 4: stale links (URLer udenfor aktuel staging) ---------------------
echo "--- Stale links (URLer hos '$RETAILER' som ikke findes i $STAGING):"
STALE="$("$PSQL" "${CONN[@]}" -w -Atc "
SELECT count(*) FROM product_retailer_links l
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = '$RETAILER'
  AND l.product_url NOT IN (SELECT url FROM $STAGING);")"
echo "    $STALE (forventes >0 ved limited editions — friskheds-filteret skjuler dem)"

echo
echo "✅ $RETAILER: import fuldført og alle kontroller kørt."
