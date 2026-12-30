# Testplan & AI-Prompts til Romkataloget (`next-rom-app`)

Princip: **Ét skridt ad gangen, nul unødige dependencies, og kun tests der fanger reelle fejl i datapipelinen og frontenden.**

## Arkitektur-kontekst (vigtigt for AI-agenten)
* **TypeScript-tests** køres med Nodes indbyggede test-runner via `tsx --test` (`import { test } from "node:test"` og `import assert from "node:assert/strict"`), præcis som i `tests/search.test.ts`. Installer **ikke** Jest eller Vitest.
* **Python-tests** køres med standard `unittest` (eller `pytest`) under Python 3.10+ mod `scripts/scrape/common.py` uden netværkskald.
* **Gatekeeper:** `scripts/verify.mjs` (`npm run verify`) er projektets samlede sundhedstjek.

---

## Overblik

| # | Trin | Målfil(er) | Risiko | Status |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Python scraper-hjælpere (`common.py`) | `scripts/scrape/test_common.py` | Ingen (kun test) | [x] |
| 2 | Kontrakt- & sanity-test af import-SQL | `tests/import-sql.test.ts` | Ingen (kun test) | [x] |
| 3 | Datalag & transformationer (`products.ts`) | `lib/data/products.ts`, `tests/products-data.test.ts` | Lav | [x] |
| 4 | Edge cases & null-safety i søgeparser | `tests/search.test.ts` | Ingen (kun test) | [x] |
| 5 | Integration i `verify.mjs` og `package.json` | `scripts/verify.mjs`, `package.json` | Lav | [x] |

---

## Prompt 1: Enhedstests til Python-scraperne (`scripts/scrape/common.py`)

> **Formål:** Samtlige ~25 butiks-scrapere er afhængige af `scripts/scrape/common.py`. En enkelt regex-rettelse for én butik må aldrig lydløst ødelægge priser, lagerstatus eller multi-flaske-filtrering for de andre.

### Kopiér denne prompt:

```text
Læs `AGENTS.md` og `scripts/scrape/common.py`.

Opret en ny testfil `scripts/scrape/test_common.py` baseret på Pythons indbyggede `unittest` (kræver Python 3.10+, ingen eksterne pakker, ingen netværkskald).

Skriv grundige, deterministiske enhedstests for alle funktioner i `scripts/scrape/common.py`:

1. `to_float()`:
   - Danske priser med komma og tusindtals-punktum: `"329,95"` -> `329.95`, `"1.299,95 kr."` -> `1299.95`
   - Dansk tusindtalsseparator uden ører: `"1.299"` -> `1299.0`, `"1.299,-"` -> `1299.0`
   - Dynamicweb punktum-decimal (1-2 decimaler): `"229.00"` -> `229.0`, `"219.5"` -> `219.5`
   - Ugyldigt/tomt input: `None`, `""`, `"Udsolgt"` -> `None`

2. `coerce_stock()`:
   - Sikr at `"Ikke på lager"` returnerer `False` (selvom strengen indeholder `"på lager"`).
   - Sikr at `"Udsolgt"`, `"Forudbestil"`, `"Out of stock"`, `None` og `""` alle returnerer `False` (må ALDRIG returnere `None`).
   - Sikr at `"På lager"`, `"Kun 2 på lager"`, `"Få på lager"` og `True` returnerer `True`.

3. `EXCLUDE_NAME` og `filter_multi_bottle()`:
   - Skal frasortere: julekalendere, smagekasser, gavekort, alkoholfri, likør, `romkugler`, `rum cream`, `Torabhaig`, `smag, lyt`, samt multi-flasker som `"6x10cl"`, `"24 stk x 2cl"`, `"3 x 20 ml"`.
   - SKAL beholde: almindelige enkeltflasker samt gaveæsker med glas (fx `"Don Papa Baroko inkl. 2 glas"`, `"Planteray XO Gaveæske"`).

4. `to_volume_cl()` og `juuls_volume_fix()`:
   - `"70cl"`, `"70 cl"`, `"0,7 L"`, `"0.7 liter"`, `"700 ml"` -> `70.0`
   - Juuls-særtilfælde: `"Eco Pouch"` -> `280.0`, `"Magnum"` -> `150.0`, `"BIB"` / `"Bag in Box"` -> `300.0`

5. `to_ean()` og `to_abv()`:
   - `to_ean()`: gyldige 8-14 cifre beholdes; interne shop-SKU'er på <8 eller >14 cifre (samt `None`) giver `None`.
   - `to_abv()`: `"40% vol"`, `"40,5 %"`, `"57.2%"` -> float; tekst uden `%` -> `None`.

6. `is_product_url()`, `clean_description()`, `sql_str()`, `normalize_name_py()` og `dedupe_rows()`:
   - `/opskrift/` og `/cocktail/` afvises i `is_product_url()`.
   - `clean_description()` erstatter `\r` og `\n` med mellemrum (ingen sammenlimede ord) og kollapser whitespace.
   - `sql_str()` fordobler apostroffer (`'`), fjerner NUL-bytes (`\x00`) og returnerer `"NULL"` ved `None`.
   - `dedupe_rows()` fjerner dubletter med samme `(normalize_name_py(name), volume_cl)` uanset URL-variant og beholder første forekomst.
   - `write_import_sql()` skriver til en midlertidig fil (`tempfile`), muterer `rows` in-place via `filter_multi_bottle`, inkluderer `TRUNCATE`, og producerer gyldige `INSERT INTO`-linjer uden NUL-bytes.

Kør til sidst testen med Python 3.10+ og vis resultatet. Rør ikke produktionskoden medmindre du finder en reel bug (og spørg først).
```

---

## Prompt 2: Kontrakt- og Sanity-tests på `scripts/import/*_import.sql`

> **Formål:** Fanger fejl i de genererede SQL-filer *før* de importeres i Supabase – bl.a. manglende `TRUNCATE`, korrupte priser eller billeddomæner, der ikke er whitelistet i `next.config.ts`.

### Kopiér denne prompt:

```text
Læs `AGENTS.md`, `next.config.ts` (specifikt `images.remotePatterns`) og et par filer i `scripts/import/*_import.sql`.

Opret en ny testfil `tests/import-sql.test.ts` med `node:test` og `node:assert/strict` (køres med `npx tsx --test tests/import-sql.test.ts`).

Testen skal scanne alle `scripts/import/*_import.sql`-filer (undtagen backfill/split-hjælpefiler) og verificere følgende invarianter:

1. Struktur og sikkerhed:
   - Filen indeholder `CREATE TABLE IF NOT EXISTS stg_`
   - Filen indeholder `TRUNCATE stg_<shop>;` FØR første `INSERT INTO` (kritisk pga. `import_shop`s `DISTINCT ON`-deduplikering).
   - Filen indeholder `ENABLE ROW LEVEL SECURITY;`
   - Filen indeholder `SELECT * FROM import_shop(`
   - Filen indeholder ingen `\x00` (NUL-bytes).
   - Hver `INSERT INTO`-linje slutter med `);`.

2. Data-sanity på de indsatte rækker:
   - `in_stock` er altid `TRUE` eller `FALSE` (aldrig `NULL`).
   - Produkt-URL indeholder ikke `/opskrift/` eller `/cocktail/`.
   - `price_dkk` (når den ikke er `NULL`) er et fornuftigt tal (> 20 kr. og < 100.000 kr.), så tusindtals-/decimalfejl fanges.
   - `abv` (når den ikke er `NULL`) ligger mellem 10 og 95.
   - `ean` (når den ikke er `NULL`) består udelukkende af 8–14 cifre.

3. Billeddomæner mod `next.config.ts`:
   - Udtræk alle `image_url`-værdier fra `INSERT`-linjerne og verificér, at deres `hostname` matcher et af domænerne i `images.remotePatterns` i `next.config.ts`.
   - Hvis en fil har en `image_url` fra et ukendt domæne, skal fejlbeskeden tydeligt skrive hvilken SQL-fil og hvilket hostname der mangler.

Kør testen med `npx tsx --test tests/import-sql.test.ts` og rapportér eventuelle fund i de eksisterende SQL-filer.
```

---

## Prompt 3: Enhedstests af datatransformation i `lib/data/products.ts`

> **Formål:** Sikrer at prisfiltrering, `volume_ml` -> `volume_cl` konvertering, paginering over 1.000 rækker (PostgREST-loftet) og "Månedens fund"-fallback aldrig regner forkert eller sender overflødige kolonner til klienten.

### Kopiér denne prompt:

```text
Læs `lib/data/products.ts` og `tests/search.test.ts`.

Vi vil teste den rene forretnings- og transformationslogik i `lib/data/products.ts` uden at kalde den levende Supabase-database.

Trin 1: Udtræk nænsomt de rene datatransformationer i `lib/data/products.ts` som eksporterede hjælpefunktioner (uden at ændre de eksisterende eksporterede async-funktioners signatur eller opførsel):
- Mapping og filtrering af forsidelisten (`productsData` + `pricesData` -> `ProductListItem[]`)
- Udvælgelse af "Månedens fund" (både prisfalds-grenen mod `lowestByProductId` og fallback-sorteringen efter `retailer_count` / `lowest_price`)
- Opbygning af `offers` og `priceHistory` i `getProductDetail`
- `fetchAll()` paginerings-hjælperen

Trin 2: Opret `tests/products-data.test.ts` med `node:test` og `node:assert/strict`, der tester:
1. Forsideliste-mapping:
   - Kun produkter der findes i `product_lowest_prices` medtages (udsolgte/prisløse produkter filtreres fra).
   - `volume_ml: 700` konverteres til `volume_cl: 70` (afrundet), og `volume_ml: null` bliver `volume_cl: null`.
   - Rå database-kolonner som `volume_ml` eller `description` lækker IKKE med ud i `ProductListItem`-objektet (payload-beskyttelse).
2. `getProductDetail`-transformation:
   - `offers` indeholder KUN links med `in_stock === true` og `price !== null`, sorteret stigende efter pris.
   - `priceHistory` bevarer stadig historikpunkter for forhandlere, der aktuelt er udsolgt (`in_stock === false`).
   - Manglende forhandlernavn falder pænt tilbage til `"Ukendt forhandler"` / `"Ukendt"` uden at kaste fejl.
3. "Månedens fund"-udvælgelse:
   - Vælger det største prisfald, der STADIG har en aktuel pris i `product_lowest_prices`.
   - Ignorerer et prisfald, hvis produktet i mellemtiden er udsolgt alle steder.
   - Fallback (når ingen gyldige prisfald findes) vælger produktet med højest `retailer_count`, og ved lighed laveste `lowest_price`.
   - Returnerer korrekt `editorialLine` for både prisfald, >1 forhandler og 1 forhandler.
4. `fetchAll()` paginering:
   - Med en simpel mock af `.from().select().order().range(from, to)`: verificér at en tabel med fx 2.500 rækker kalder `.range()` 3 gange (`0..999`, `1000..1999`, `2000..2999`) og returnerer alle 2.500 rækker samlet.

Kør `npm run verify -- --skip-build` og `npx tsx --test tests/*.test.ts` bagefter for at bekræfte at alt er grønt.
```

---

## Prompt 4: Udvidelse af søge- og filtertests (`tests/search.test.ts`)

> **Formål:** Udbygger den eksisterende `tests/search.test.ts` med beskyttelse mod "dirty data" (`null`-værdier fra scrapere) og danske specialtilfælde.

### Kopiér denne prompt:

```text
Læs `lib/search/query.ts` og `tests/search.test.ts`.

Udvid `tests/search.test.ts` med en ny sektion til edge cases og "dirty data" fra databasen:
1. Null-safety: Produkter hvor `brand: null`, `category: null`, `country: null` må aldrig kaste en runtime-fejl under `productMatches()`.
2. Accenter og specialtegn: Test hvordan søgning håndterer fx `"añejo"`, `"års"`, `"æøå"` og store/små bogstaver på tværs af produktnavn, brand og land.
3. Grænseværdier på pris:
   - Præcis på grænsen ved `"under 500"` (pris = 500 ekskluderes, 499 inkluderes).
   - Præcis på grænsen ved `"over 500"` (pris = 500 inkluderes).
   - Præcis på grænsen ved `"til 500"` (`480` inkluderes, `520` ekskluderes jf. `[min, max)`).
   - Tusindtals-punktum i intervaller: `"mellem 1.000 og 1.500 kr."` og `"1.000-2.000"`.

Kør `npm test` og verificér at alle tests består.
```

---

## Prompt 5: Kobl alle tests ind i `scripts/verify.mjs` og `package.json`

> **Formål:** Gør test-suiten til en fast del af `npm run verify`, så ingen fremtidig ændring kan bestå `verify` hvis en TS- eller Python-test fejler.

### Kopiér denne prompt:

```text
Læs `package.json` og `scripts/verify.mjs`.

1. Opdater `"test"`-scriptet i `package.json`, så det kører samtlige TypeScript-testfiler i `tests/` (fx `"tsx --test tests/*.test.ts"`).
2. Tilføj et `"test:py"`-script i `package.json`, der kører Python-enhedstestene i `scripts/scrape/test_common.py` med Python 3.10+ (brug `python3.11` hvis tilgængelig, ellers `python3`).
3. Udvid `scripts/verify.mjs`, så den efter ESLint (og før `next build`) automatisk kører:
   - TypeScript unit tests (`tsx --test tests/*.test.ts`)
   - Python scraper unit tests (`scripts/scrape/test_common.py`)
   Begge trin skal køre selv når `--skip-build` er sat, da de tager under 1 sekund.

Kør `npm run verify -- --skip-build` og bekræft at alle tjek passerer.
```
