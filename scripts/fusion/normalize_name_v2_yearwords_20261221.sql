-- ============================================================
-- NORMALIZE_NAME_V2 V3 (2026-12-21): år-ords-systematik dræbes ved roden
-- "12 år" / "12 års" / "12 years" / "12 year" / "12 Y.O." / "12 años"
-- giver alle nøglen "el dorado 12" fremover. Baggrund: El Dorado 12 års/years
-- genopstod efter Etape 3-import (runde 6-supplement ryddede den én gang,
-- men normalize_name_v2 normaliserer stadig ikke år-ord → hver importrunde
-- kan genplante frøene). Jonas-krav 2026-12-21: "fixet en gang for alle".
--
-- RØKKEFØLGE:
-- (1) KØR AUDIT-QUERYEN NEDENFOR FØRST (read-only) og gennemgå listen —
--     v3-nøglerne ændrer auto-fusionens kandidatgrundlag, og listen viser
--     alle nye kollisioner (forventet: El Dorado 12 + evt. få andre Etape 3-
--     navnevarianter; ALLE på listen skal være rene navnevarianter af samme
--     flaske — ved tvivl: fuser dem ikke, de optræder bare på listen).
-- (2) Kør derefter CREATE OR REPLACE nederst (transaktionen med fusions-scriptet
--     fusion_round11b_el_dorado_12.sql er uafhængig af dette).
--
-- BEMÆRK: normalize_name_v2 er LIVE-funktion (bruges af fusions-kandidat-
-- queries); products.normalized_name er stadig v1 og røres IKKE her.
-- ============================================================

-- ============================================================
-- AUDIT (read-only): alle produktpar der kolliderer under v3-nøglen
-- men HARDETOLKES her — de viste par er nye auto-fusionskandidater.
-- ============================================================
WITH keys AS (
  SELECT p.id, p.slug, p.name, p.volume_ml, p.abv,
    btrim(regexp_replace(
      regexp_replace(
        regexp_replace(
          regexp_replace(
            regexp_replace(
              regexp_replace(
                regexp_replace(
                  regexp_replace(
                    lower(coalesce(p.name, '')),
                      '''', '', 'g'),
                    '[0-9]+([.,][0-9]+)?\s*%\s*(vol)?', '', 'g'),
                  '\y\d+([.,][0-9]+)?\s*(cl|ml|l|liter)\y', '', 'g'),
                '\y(years?|års?|aars?|años?|anos?)\y', '', 'g'),
              '\y(y\.o|yo|y o)\y', '', 'g'),
            '\y(rom|rum)\y', '', 'g'),
          '[[:punct:]]', ' ', 'g'),
        '\s+', ' ', 'g')) AS v3_key
  FROM products p
)
SELECT a.slug AS produkt_a, a.name AS navn_a, a.volume_ml AS vol_a, a.abv AS abv_a,
       b.slug AS produkt_b, b.name AS navn_b, b.volume_ml AS vol_b, b.abv AS abv_b
FROM keys a
JOIN keys b ON a.id < b.id
  AND a.v3_key = b.v3_key
  AND coalesce(a.volume_ml, -1) = coalesce(b.volume_ml, -1)
  AND coalesce(round(a.abv::numeric, 1), -1) = coalesce(round(b.abv::numeric, 1), -1)
ORDER BY a.v3_key, a.slug;

-- ============================================================
-- V3-FUNKTIONEN (kør efter audit-gennemgang):
-- ============================================================
-- CREATE OR REPLACE FUNCTION normalize_name_v2(raw text) RETURNS text
-- LANGUAGE sql IMMUTABLE AS $$
-- SELECT btrim(regexp_replace(
--        regexp_replace(
--        regexp_replace(
--        regexp_replace(
--        regexp_replace(
--        regexp_replace(
--        regexp_replace(
--        regexp_replace(
--          lower(coalesce(decode_entities(raw), '')),
--          '''', '', 'g'),                                    -- apostroffer
--          '[0-9]+([.,][0-9]+)?\s*%\s*(vol)?', '', 'g'),      -- "40%", "41,2% vol"
--          '\y\d+([.,][0-9]+)?\s*(cl|ml|l|liter)\y', '', 'g'), -- "70 cl", "1 liter"
--          '\y(years?|års?|aars?|años?|anos?)\y', '', 'g'),    -- NY: år/years/años
--          '\y(y\.o|yo|y o)\y', '', 'g'),                      -- NY: Y.O.-varianter
--          '\y(rom|rum)\y', '', 'g'),                        -- rom/rum som ord
--          '[[:punct:]]', ' ', 'g'),
--        '\s+', ' ', 'g'));
-- $$;
