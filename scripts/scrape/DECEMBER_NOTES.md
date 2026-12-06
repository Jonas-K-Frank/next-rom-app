# Code-noter fra december-importen 2026-12-05

Funds og fix-opgaver fra prisenrunden 2026-12-05 (Juuls færdig tidligere; Whisky.dk og Whiskyeksperten denne runde). Læs sammen med PLAYBOOK.md.

## 1. whiskydk.py — filtrér ikke-produkter (KRITISK, gentag hver runde)
Whisky.dks blog- og opskriftssider sneg sig ind i produktlisten som 0-krone-rækker:
- "Mojito opskrift med Bacardi Carta Blanca" (…/shop/mojito-opskrift-17860p.html)
- "To gode kammerater…" blogindlæg (…/shop/to-gode-kammerater-20261p.html)

Begge var importeret i november og skulle renses ud af databasen manuelt (links, prices og produkter slettet).

**Regel ved scrape-tid:** kassér rækker hvor `price_dkk == 0 AND in_stock == False AND volume_cl IS NULL AND abv IS NULL`.
**Desuden:** URL-filter på `/opskrift/` og `/blog/` (eller tilsvarende) i workflows, som aftalt 2026-11-28.

## 2. whiskyeksperten.py — html.unescape() + www-normalisering
- Navnene indeholdt HTML-entities (`&#039;`, `&quot;`): 39 produkter matchede ikke eksisterende produkter → importen var tæt på at skrive dubletter. Kør `html.unescape()` på navn (og helst alle tekstfelter) ved scrape-tid.
- URLer skal normaliseres til én host-form (www konsekvent med eller uden). Blandingen af `whiskyeksperten.dk` og `www.whiskyeksperten.dk` gav 52 falske stale-links og var medvirkende til ~52 dublet-produkter, som skulle fusions-renses manuelt.

## 3. common.py — dedupe_rows() på (navn, volumen), ikke kun URL
Kendt TO-DO fra Juuls-runden, bekræftet igen: URL-varianter af samme produkt ("-1"-suffikser osv.) skal dedupes på (normaliseret navn + volumen), ellers opstår dublet-staging-rækker.

## 4. import_shop v3 — robustere matching (databasemigration)
To forbedringer, som havde forhindret alt manuelt arbejde med Whiskyeksperten:
- **URL-match med www-stripping:** `replace(url, '://www.', '://')` ved sammenligning af staging-URL med link-URL (3a-trinnet), så www-blandede butikssider ikke skaber "falske stale" eller nye links til samme produkt.
- **Navn-match med apostrofe/accent-normalisering:** navne som "Chairman's Reserve" vs "Chairmans Reserve" og "El Dorado 12 År" vs "El Dorado Rum 12 år" må ikke give anledning til nye produkter, når samme (butik, URL-normaliseret produkt) findes. Overvej at lade produktsøgning falde tilbage på URL-match før navn-match opretter noget nyt.

## 5. Mindre noter
- Staging-tabelnavne er IKKE ens i alle filer: whisky.dk → `stg_whisky_dk`, Whiskyeksperten → `stg_whiskyeksperten_dk`. Import-filens CREATE TABLE-linje er altid sandheden.
- Supabase SQL-editoren afviser filer > ~1 MB (whisky_dk_import.sql var 1,39 MB). Ved store filer: split i bidder à ≤250 KB i `scripts/import/whisky_dk_split/` (mønster: 01_opsaetning, 02-08_inserts, 09_kontrol). Overvej at gøre splitting automatisk i det script, der genererer import-SQL.
- Temp-tabeller overlever ikke mellem queries i Supabase-editoren (ny session pr. query). Brug almindelige tabeller + DROP bagefter.
- Tjek-volumen-query ved import: brug NOT EXISTS på (navn + volumen) i stedet for ren navn-join — samme navn med flere størrelser (70/100 cl) giver ellers falske kryds-match.
