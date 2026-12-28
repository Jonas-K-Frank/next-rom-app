# 🥃 PLAYBOOK: Månedlig opdateringsrunde — Romkataloget

> Køres af **Vibe Code** på denne maskine (Work-sandboxen har ikke adgang til
> butikkernes sites). Alle scrapere ligger i `scripts/scrape/` og skriver
> færdige import-SQL-filer til `scripts/import/`.

## Forudsætninger

- Python 3.11+ med `requests`: `python3 -m pip install requests` (én gang)
- Supabase SQL Editor åben (https://supabase.com/dashboard)
- Arbejd ALTID fra dette repo på Lageret — aldrig `~/Documents/Web/DEADnext-rom-app`!

## Trin 1 — Gen-scrape pr. butik (SPØRG JONAS FØR HVER ENKELT BUTIK)

Rækkefølge og kommandoer. **Før hver butik: vis Jonas kommandoen og få OK.**

| # | Butik | Kommando | Noter |
|---|---|---|---|
| 1 | Juuls Vine | `python3 scripts/scrape/juuls.py` | Dynamicweb, data-product-*-attributter, ECO Pouch/Magnum/BiB-fix |
| 2 | Whiskyeksperten | `python3 scripts/scrape/whiskyeksperten.py` | Filtrér `'+e.link_rewrite+'`-spøgelser |
| 3 | Kokkens Vinhus | `python3 scripts/scrape/kokkens.py` | JSON-LD Product på produktsider |
| 4 | HJ Hansen Vin | `python3 scripts/scrape/hjhansen.py` | Billede: src står FØR class (kendt fælde) |
| 5 | Vin Med Mere | `python3 scripts/scrape/vinmedmere.py` | cp1252! Pris KUN fra offers-blokken (teaser-fælde) |
| 6 | Føtex | `python3 scripts/scrape/foetex.py` | Algolia-API, brand+navn altid kombineret, ABV ved navne-kollisioner |
| 7 | Uhrskov Vine | `python3 scripts/scrape/uhrskov.py` | Anubis PoW løses automatisk (~11 s) |
| 8–10 | Whisky.dk, Rombo.dk, Spitus.dk | Se "Ikke-dokumenterede butikker" nedenfor | |

**Fælles regler (indbygget i common.py):** URL-filter `/opskrift/`, `/cocktail/`;
`in_stock` aldrig NULL (ukendt → FALSE); beskrivelser `\n` → mellemrum.

## Trin 2 — Import pr. butik

For hver butik, i Supabase SQL Editor:

1. Åbn `scripts/import/<shop>_import.sql` og kør HELE filen
   (CREATE IF NOT EXISTS → TRUNCATE → INSERTs → `import_shop(...)`-kald)
2. Kør kontrolqueryen sidst i filen (antal/på lager/udsolgt/uden volumen/uden
   ABV/prisspænd) og **send output til Jonas/Vibe-Work**
3. Sanity: prisspænd skal variere realistisk; antal skal ligge i nærheden af
   sidste runde (tabellen i KNOWLEDGE.md). Store afvigelser = stop og Undersøg.

## Trin 3 — Ikke-dokumenterede butikker (Whisky.dk, Rombo, Spitus)

Metoderne fra disse butikker er ikke dokumenteret i vidensbasen ("færdig
tidligere"). Vibe Code skal:

1. Inspektér sitets struktur (catalog-HTML) og udled parse-metoden
2. Genbrug `common.py` (skriv en `scripts/scrape/<shop>.py` på samme mønster)
3. URL-mønstre kan findes i de gamle import-SQL-filer (`scripts/import/rombo_import.sql`, `spitus_import.sql`)
4. **Whisky.dk kendte faldgruber:** URL-filter `/opskrift/` + `/cocktail/`
   (Mojito-siden!); volumen-miniaturer fik 50 i stedet for 700 — parse volumen
   fra produktsiden, ikke thumbnail-tekst; ryd den gamle opskrifts-række i staging
5. Efter hver ny butik: tjek at butikkens billededomæne er i `remotePatterns`
   i `next.config.ts` (verificér med split_part-query mod levende DB — udled
   ALDRIG billededomæner fra filer!)

## Trin 4 — Samlet fusion (ÉN gang, efter ALLE 10 butikker)

1. Kør `scripts/scrape/fusion_round5_abv.sql` (BEGIN … kontroloutput)
2. Vis Jonas kontroloutputtet: merge_klynger, slettede_produkter, dovende links
3. **Jonas bekræfter FØR COMMIT** (ellers ROLLBACK)
4. Efter commit: kør pg_trgm-kandidatlisten (ligger i samme fil)
5. Manuel gennemgang sammen med Jonas — **ved tvivl INGEN fusion**
6. Godkendte par fuses manuelt (skabelon: fusion_round4_manual.sql-mønster)

## Trin 5 — Verifikation

```sql
-- Totale tal + tvær-butikstælling + dovende links
SELECT (SELECT COUNT(*) FROM products) AS produkter,
       (SELECT COUNT(*) FROM product_retailer_links) AS links,
       (SELECT COUNT(*) FROM product_retailer_links l
        WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id)) AS dovende,
       (SELECT COUNT(*) FROM (
          SELECT l.product_id FROM product_retailer_links l
          GROUP BY l.product_id HAVING COUNT(DISTINCT l.retailer_id) > 1) x) AS tværbutik;

-- Frontend-tal (skal matche det, sitet viser)
SELECT * FROM catalog_stats;

-- Billededomæner (remotePatterns-tjek)
SELECT split_part(split_part(image_url,'//',2),'/',1), COUNT(*)
FROM products WHERE image_url IS NOT NULL GROUP BY 1 ORDER BY 2 DESC;
```

## Trin 6 — Rettinger + deploy

1. Evt. `hjh_images_fix`-agtige UPDATE-filer (match på product_url)
2. `npm run verify` — SKAL fejlefrit FØR push (kendt faldgrube: TS2307 på
   `.next/types/validator.ts` er forældet build-cache → kør `next build`
   og verify igen)
3. Commit + push → Vercel deploy → tjek romkataloget.dk viser nye priser
   (ISR-cache opdateres ved deploy)
4. Sitemap-genindsendelse er normalt unødvendig; GSC kun ved store URL-ændringer

## Efter runden: rapportér til Vibe-Work

Send til Vibe Work-chat: pr. butik (antal før/efter, prisspænd, afvigelser),
fusionsresultat (klynger/sletninger), tvær-butikstælling, deploy-status.
Vibe Work opdaterer vidensbasen med lærdomme.

## LEVEREGLE 2026-12-28: genimportér ALDRIG filer fra en tidligere runde

En import-fil hører til SIN EGEN scrape-runde. Fusionsrunder og manuelle
rydninger sletter produkter EFTER filen blev genereret — genimport af en
gammel fil genskaber dem:
- Fusions-tabere (runde 7-10) dukker op som nye forældreløse produkter
  (observeret: 299 forældreløse mod 24 kendte historiske)
- Manuelt slettede ikke-produkter (whisky.dk Mojito-opskrift + blogindlæg)
  kommer tilbage med links og priser

Derfor: kør `scripts/run/import_shop.sh`/`run_all.sh` KUN på filer fra den
aktuelle runde. Runneren blokerer filer ældre end 40 dage (kan kun tvinges
med --force — brug det aldrig omkring en fusionsrunde). Ved fejl undervejs
i en runde: ret og genkør SAMME rundes fil, ikke en ældre.

## FUSION FRA LAG 2 (2026-12-28): regler gør beslutninger varige

Installation (ÉN gang): psql-kør `supabase/migrations/
20261228160000_add_fusion_rules.sql` → `scripts/fusion/
fusion_rules_seed_20261228.sql` (seed fra redirect-journalerne) →
besvar kontrol R2/R3/R4 i seed-outputtet (slet suspekte regler med
DELETE). Derefter er maskinen køreklar.

Månedlig fusionsrækkefølge efter import:

1. `UPDATE products SET volume_ml = NULL WHERE volume_ml = 0;` (h1-hygiejne)
2. `psql -f scripts/fusion/fusion_auto_v2.sql` — fuserer automatisk:
   v2-nøgle-klynger (eksakte) + fusion_rules (godkendte navnevarianter
   m. volumen/ABV-vagter). LÆS RP1/RP2a (fusioner) og RP2b (sprunne
   regelmatch) + K1-K4. Alt ruller tilbage ved fejl.
3. `psql -f scripts/fusion/fusion_candidates_v3.sql` — kandidatrapport:
   Liste H (sim > 0,75, Jonas-godkendelse), Liste M (0,35-0,75),
   Liste B (NULL-volumen vs reel). Allerede regeldækkede og blokerede
   par er udelukket — listen bliver kortere for hver runde.
4. Jonas godkender/afviser: godkendte par → manuelt fusions-script;
   afviste → block-regel (se levereglen nedenfor).
5. Redirects fra K4 → next.config.ts (kollisionstjek!), commit/push/deploy.

## LEVEREGLE 2026-12-28: ALLE fusions-beslutninger skal fanges som regler

Et fusions-script uden regel-fangst er en beslutning, der skal træffes
igen næste måned (genplant-mønstret: Santiago/Abuelo/El Dorado 12).
- GODKENDT par: kald `SELECT romkat_capture_fusion_rule('<taber-id>',
  '<keeper-id>', 'runde NN');` for HVERT par — INDEN taber-rækkerne
  slettes (funktionen AFBRYDER med fejl hvis navnene er væk; den skal
  kaldes inde i fusions-transaktionen).
- AFVIST par: kald `SELECT romkat_capture_block_rule('<id-a>', '<id-b>',
  'runde NN afvist: <grund>');` — så rapporteres parret aldrig igen.
- Ved tvivl ingen fusion gælder stadig: tvivls-kandidater sættes IKKE
  som block-regel uden Jonas' eksplicitte afvisning.
