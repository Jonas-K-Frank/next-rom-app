-- ============================================================
-- FUSIONSRUNDE 6 (auto) — efter Etape 2 (butik 19-24, 2026-12-12)
-- Nøgle: normalize_name_v2(name) + COALESCE(volume_ml,0) + COALESCE(abv,0)
--
-- Forbedringer vs. runde 5 (lærdomme indbygget):
--  * FULD KONFLIKTMODEL i auto-scriptet fra start (fra runde 5-manualen):
--    taber-links der kolliderer med keeper's link for SAMME butik får
--    flyttet priser (dedupe på scraped_at) og slettes FØR hoved-flytningen.
--  * URL-konflikt-vagt: taber-links hvis product_url allerede findes på
--    et produkt UDENFOR klyngen springes over og rapporteres (går til
--    manuel gennemgang — Jonas godkender).
--  * normalize_name_v2() kaldes LIVE (normalized_name-kolononne er v1).
--  * NULL-volumen (nøgle 0) fuserer KUN med andre NULL — 0-vs-700-par
--    klares via fusion_round6_candidates.sql Liste B (Jonas godkender).
--  * Ved tvivl ingen fusion: kun eksakte nøgle-klynger fuseres her.
-- ============================================================

BEGIN;

-- Kontrol 0: har vi normalize_name_v2? (afbryd HELT hvis ej)
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'normalize_name_v2 findes ikke — AFBRUDT, intet fuset';
  END IF;
END $$;

-- Kontrol 1: før-tal
CREATE TEMP TABLE fusion6_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- Klynger: alle produkter der deler (v2-navn, volumen, abv) med mindst ét andet
CREATE TEMP TABLE fusion6_members AS
WITH keys AS (
  SELECT id, name, volume_ml, abv,
         normalize_name_v2(name) AS kname,
         COALESCE(volume_ml, 0)   AS kvol,
         COALESCE(abv, 0)          AS kabv
  FROM products
),
klynger AS (
  SELECT kname, kvol, kabv, count(*) AS n
  FROM keys
  GROUP BY 1, 2, 3
  HAVING count(*) > 1
)
SELECT k.id, k.kname, k.kvol, k.kabv, kl.n AS klynge_stoerrelse
FROM keys k
JOIN klynger kl ON kl.kname = k.kname AND kl.kvol = k.kvol AND kl.kabv = k.kabv;

-- Keeper pr. klynge = mindste id (stabil konvention)
CREATE TEMP TABLE fusion6_keeper AS
SELECT kname, kvol, kabv, min(id::text)::uuid AS keeper_id
FROM fusion6_members
GROUP BY 1, 2, 3;

-- Rapport pr. klynge (Jonas' kontroljournal)
SELECT m.kname AS fusionsnavn, m.kvol AS volumen, m.kabv AS abv,
       m.klynge_stoerrelse AS antal_produkter,
       k.keeper_id,
       string_agg(p.name, ' | ' ORDER BY p.id::text) AS medlemmer
FROM fusion6_members m
JOIN fusion6_keeper k USING (kname, kvol, kabv)
JOIN products p ON p.id = m.id
GROUP BY m.kname, m.kvol, m.kabv, m.klynge_stoerrelse, k.keeper_id
ORDER BY m.klynge_stoerrelse DESC, m.kname;

-- ============ STEP A: konflikt-links (samme butik hos keeper OG taber) ============
CREATE TEMP TABLE fusion6_konflikt AS
SELECT ml.id AS taber_link_id, kl.id AS keeper_link_id
FROM fusion6_members m
JOIN fusion6_keeper k USING (kname, kvol, kabv)
JOIN product_retailer_links ml ON ml.product_id = m.id
JOIN product_retailer_links kl ON kl.product_id = k.keeper_id
                               AND kl.retailer_id = ml.retailer_id
WHERE m.id <> k.keeper_id;

-- Flyt priser fra taber-link til keeper-link (kun hvis ikke samme-dags-dublet)
UPDATE prices p
SET link_id = kon.keeper_link_id
FROM fusion6_konflikt kon
WHERE p.link_id = kon.taber_link_id
  AND NOT EXISTS (SELECT 1 FROM prices kp
                  WHERE kp.link_id = kon.keeper_link_id
                    AND kp.scraped_at = p.scraped_at);

-- Slet de afhandede taber-links
DELETE FROM product_retailer_links l
USING fusion6_konflikt kon
WHERE l.id = kon.taber_link_id;

-- ============ STEP B: flyt resterende links til keeper ============
-- (URL-konflikt-vagt: links hvis URL findes på produkt UDENFOR klyngen
--  springes over — de rapporteres i kontrol 2b til manuel gennemgang.)
UPDATE product_retailer_links l
SET product_id = k.keeper_id
FROM fusion6_members m
JOIN fusion6_keeper k USING (kname, kvol, kabv)
WHERE l.product_id = m.id
  AND l.product_id <> k.keeper_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ STEP C: slet de nu linkløse taber-produkter ============
DELETE FROM products p
USING fusion6_members m
JOIN fusion6_keeper k USING (kname, kvol, kabv)
WHERE p.id = m.id
  AND p.id <> k.keeper_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol 2: efter-tal + sundhedstjek
SELECT
  (SELECT produkter FROM fusion6_pre)  AS produkter_foer,
  (SELECT count(*) FROM products)      AS produkter_efter,
  (SELECT links FROM fusion6_pre)      AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_links_skal_vaere_0,
  (SELECT count(*) FROM fusion6_konflikt) AS konfliktlinks_afhandlet;

-- Kontrol 2b: evt. tilbageblevne taber-medlemmer (URL-konflikt) til manuel review
SELECT p.id, p.name, p.volume_ml, p.abv
FROM products p
JOIN fusion6_members m ON m.id = p.id
JOIN fusion6_keeper k USING (kname, kvol, kabv)
WHERE p.id <> k.keeper_id;

COMMIT;
