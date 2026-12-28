#!/usr/bin/env bash
# run_all.sh: importer flere (eller alle) butikker sekventielt med import_shop.sh.
#
# Kørsel:
#   bash scripts/run/run_all.sh                  (alle butikker i scripts/import/)
#   bash scripts/run/run_all.sh juuls dahls     (udvalgte)
#   bash scripts/run/run_all.sh --dry-run       (kun pre-checks, ingen database)
#   bash scripts/run/run_all.sh juuls --dry-run
#
# Butikker med manglende/forkerte filer markeres FEJL og springes over;
# resten fortsætter. Samlet oversigt til sidst. Sikkerhed: alle pre-checks
# køres for ALLE butikker FØR nogen database berøres.

set -uo pipefail

DRY_RUN=0
ARGS=()
for a in "$@"; do
  if [[ "$a" == "--dry-run" ]]; then DRY_RUN=1; else ARGS+=("$a"); fi
done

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

if [[ ${#ARGS[@]} -gt 0 ]]; then
  SHOPS=("${ARGS[@]}")
else
  SHOPS=()
  for f in scripts/import/*_import.sql; do
    [[ -e "$f" ]] || continue
    s="${f##*/}"
    SHOPS+=("${s%_import.sql}")
  done
fi

echo "=== Romkataloget import-runde ==="
echo "Butikker (${#SHOPS[@]}): ${SHOPS[*]}"
echo

# Trin 1: pre-check ALLE filer før noget rører databasen.
FAILED_PRE=()
for s in "${SHOPS[@]}"; do
  if ! bash scripts/run/import_shop.sh "$s" --dry-run >/dev/null 2>&1; then
    FAILED_PRE+=("$s")
  fi
done
if [[ ${#FAILED_PRE[@]} -gt 0 ]]; then
  echo "PRE-CHECK FEJLEDE for: ${FAILED_PRE[*]}"
  echo "Disse springes over. Kør hver enkelt for detaljer:"
  echo "  bash scripts/run/import_shop.sh <butik> --dry-run"
  echo
fi

# Trin 2: kør de godkendte butikker.
OK=()
FAIL=()
for s in "${SHOPS[@]}"; do
  skip=0
  for f in "${FAILED_PRE[@]:-}"; do
    [[ "$f" == "$s" ]] && { skip=1; break; }
  done
  [[ $skip -eq 1 ]] && continue
  echo "--------------------------------------------------"
  if bash scripts/run/import_shop.sh "$s" $([[ $DRY_RUN -eq 1 ]] && echo --dry-run); then
    OK+=("$s")
  else
    FAIL+=("$s")
  fi
done

echo
echo "=== Samlet resultat ==="
echo "✅ OK (${#OK[@]}): ${OK[*]:-ingen}"
echo "❌ FEJL (${#FAIL[@]}): ${FAIL[*]:-ingen}"
echo "Pre-check afvist (${#FAILED_PRE[@]}): ${FAILED_PRE[*]:-ingen}"
if [[ ${#FAIL[@]} -gt 0 || ${#FAILED_PRE[@]} -gt 0 ]]; then
  exit 1
fi
