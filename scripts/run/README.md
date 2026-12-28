# scripts/run — psql-baseret import uden Supabase SQL-editoren

## Hvorfor

Supabase SQL-editoren har kostet gentagne omgange: glemte editor-tabs kørte
gamle filversioner (Supervin-dublet-importen, Bergs' gamle fil), v1-import_shop
blev kørt ved et uheld, 1,4 MB-filer skulle splittes i 9 bidder, og temp-tabeller
virker ikke på tværs af queries. `psql` eliminerer hele klassen:

- Én transaktion pr. butik — fejl ruller ALT tilbage (staging + import).
- Ingen split-bidder: psql læser selv store filer direkte.
- Pre-checks før nogen database berøres: filens header-rækketal skal matche
  det faktiske antal INSERTs (Supervin/Bergs-levereglen).
- Automatiske kontroller efter hver butik: staging-sammenfatning, prishistogram
  pr. dag, link/pris-tal og stale-links.

## Opsætning (én gang)

1. `brew install libpq`
2. Hent forbindelsen: Supabase Dashboard → Connect → **Session pooler**.
   Erstat adgangskoden i URLen (kun bogstaver/tal — specialtegn kræver
   percent-encoding).
3. Eksportér i terminalen (ALDRIG i chat, fil eller git):
   ```bash
   export DATABASE_URL='postgresql://postgres.<ref>:<adgangskode>@<host>:5432/postgres'
   ```

psql er keg-only (ikke på PATH). I Terminalen: brug `/opt/homebrew/opt/libpq/bin/psql` direkte, eller læg den på PATH én gang for alle:
```bash
echo 'export PATH="/opt/homebrew/opt/libpq/bin:$PATH"' >> ~/.zshrc
```
(runnerne i scripts/run finder psql selv via fallback-stien, PATH er kun til dine egne psql-kald).

## Kørsel

```bash
# Én butik (navn = filnavn uden _import.sql):
bash scripts/run/import_shop.sh juuls
bash scripts/run/import_shop.sh whiskyeksperten

# Alle butikker sekventielt:
bash scripts/run/run_all.sh

# Kun pre-checks (ingen database forbindelse nødvendig):
bash scripts/run/import_shop.sh juuls --dry-run
bash scripts/run/run_all.sh --dry-run
```

`run_all.sh` pre-checker ALLE filer først og afviser butikker med gamle eller
uhelbredlige filer, så en enkelt dårlig fil ikke stopper resten.

## Månedlig arbejdsgang (fra januar)

1. Kør scraperne (fx `python3.11 scripts/scrape/juuls.py`) — de genererer
   friske `scripts/import/<shop>_import.sql`.
2. `bash scripts/run/run_all.sh --dry-run` — verificér alle filer på én gang.
3. `bash scripts/run/run_all.sh` — importer alt med kontroller pr. butik.
4. Læs rapporten: forvent +1 dato i histogrammet pr. butik, prisspænd i
   samme leje som sidste runde, stale-links som forventet.
5. Derefter fusionsrunden (Lag 2-arkitekturen, se PLAYBOOK.md):
   `fusion_auto_v2.sql` (v2-nøgler + regler) → `fusion_candidates_v3.sql`
   (kandidatrapport) → Jonas' godkendelser fanges som regler → deploy.

## Bemærkninger

- Scriptet checker at `import_shop` i databasen er v2
  (`prosrc LIKE '%l.product_url <> d.url%'`) og advarer før kørsel, hvis ikke.
  Geninstallér ALDRIG v1.
- Filens egen kontrolquery køres som del af transaktionen; runneren tilføjer
  sine egne kontroller bagefter.
- Samme `DATABASE_URL`-konvention som `scripts/pg_dump_full.sh`.
