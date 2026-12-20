-- ============================================================
-- FUSIONSRUNDE 9 (auto) — efter Etape 3 (butik 25-29, 2026-12-20)
-- Nøgle: normalize_name_v2(name) + COALESCE(volume_ml,0) + COALESCE(abv,0)
--
-- Skabelon: fusion_round6_auto.sql (runde 6/7-lærdomme indbygget):
--  * FULD KONFLIKTMODEL: taber-links der kolliderer med keeper's link
--    for SAMME butik får flyttet priser (dedupe på scraped_at) og
--    slettes FØR hoved-flytningen.
--  * URL-konflikt-vagt: links hvis product_url findes på et produkt
--    UDENFOR klyngen springes over og rapporteres til manuel review.
--  * NULL-volumen (nøgle 0) fuserer KUN med andre NULL — 0-vs-700-par
--    klares via fusion_round9_candidates.sql Liste B (Jonas godkender).
--  * Ved tvivl ingen fusion: kun eksakte nøgle-klynger fuseres her.
--  * NB: Hr. Skov/Vordingborg/Gila/Glud/Bergs er (næsten) alle uden
--    volumen → de fleste nye rækker havner i Liste B, ikke her.
--    Auto-fangster vil primært være NULL+NULL+NULL-par (fx samme navn
--    uden volumen/ABV hos to nye butikker) og 700/43-par der rammer
--    eksisterende rækker.
--
-- FORUDSÆTNINGER (verificeret kørt af Jonas 2026-12-20):
--  * 0-volumen-hygiejne: UPDATE products SET volume_ml = NULL WHERE
--    volume_ml = 0 (h1) — ELLERS fuserer 0-volumen-rækker med hinanden!
--  * Falske ABV'er NULLet (h3/h5) — ELLERS sprænger ABV-nøglen klynger.
-- ============================================================

BEGIN;

-- Kontrol 0: har vi normalize_name_v2? (afbryd HELT hvis ej)
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'normalize_name_v2 findes ikke — AFBRUDT, intet fuset';
  END IF;
END $$;

-- Kontrol 1: før-tal
CREATE TEMP TABLE fusion9_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- Klynger: alle produkter der deler (v2-navn, volumen, abv) med mindst ét andet
CREATE TEMP TABLE fusion9_members AS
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

-- Keeper pr. klynge = mindste id (stabil konvention; ældste række vinder
-- — den har typisk bedste data, frosset slug og eksisterende beskrivelse)
CREATE TEMP TABLE fusion9_keeper AS
SELECT kname, kvol, kabv, min(id::text)::uuid AS keeper_id
FROM fusion9_members
GROUP BY 1, 2, 3;

-- Rapport pr. klynge (Jonas' kontroljournal — LÆS ALLE RÆKKER FØR COMMIT)
SELECT m.kname AS fusionsnavn, m.kvol AS volumen, m.kabv AS abv,
       m.klynge_stoerrelse AS antal_produkter,
       k.keeper_id,
       string_agg(p.name, ' | ' ORDER BY p.id::text) AS medlemmer
FROM fusion9_members m
JOIN fusion9_keeper k USING (kname, kvol, kabv)
JOIN products p ON p.id = m.id
GROUP BY m.kname, m.kvol, m.kabv, m.klynge_stoerrelse, k.keeper_id
ORDER BY m.klynge_stoerrelse DESC, m.kname;

-- ============ STEP A: konflikt-links (samme butik hos keeper OG taber) ============
CREATE TEMP TABLE fusion9_konflikt AS
SELECT ml.id AS taber_link_id, kl.id AS keeper_link_id
FROM fusion9_members m
JOIN fusion9_keeper k USING (kname, kvol, kabv)
JOIN product_retailer_links ml ON ml.product_id = m.id
JOIN product_retailer_links kl ON kl.product_id = k.keeper_id
                               AND kl.retailer_id = ml.retailer_id
WHERE m.id <> k.keeper_id;

-- Flyt priser fra taber-link til keeper-link (kun hvis ikke samme-dags-dublet)
UPDATE prices p
SET link_id = kon.keeper_link_id
FROM fusion9_konflikt kon
WHERE p.link_id = kon.taber_link_id
  AND NOT EXISTS (SELECT 1 FROM prices kp
                  WHERE kp.link_id = kon.keeper_link_id
                    AND kp.scraped_at = p.scraped_at);

-- Slet de afhandede taber-links
DELETE FROM product_retailer_links l
USING fusion9_konflikt kon
WHERE l.id = kon.taber_link_id;

-- ============ STEP B: flyt resterende links til keeper ============
-- (URL-konflikt-vagt: links hvis URL findes på produkt UDENFOR klyngen
--  springes over — de rapporteres i kontrol 2b til manuel gennemgang.)
UPDATE product_retailer_links l
SET product_id = k.keeper_id
FROM fusion9_members m
JOIN fusion9_keeper k USING (kname, kvol, kabv)
WHERE l.product_id = m.id
  AND l.product_id <> k.keeper_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ STEP C: slet de nu linkløse taber-produkter ============
DELETE FROM products p
USING fusion9_members m
JOIN fusion9_keeper k USING (kname, kvol, kabv)
WHERE p.id = m.id
  AND p.id <> k.keeper_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol 2: efter-tal + sundhedstjek
SELECT
  (SELECT produkter FROM fusion9_pre)  AS produkter_foer,
  (SELECT count(*) FROM products)      AS produkter_efter,
  (SELECT links FROM fusion9_pre)      AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_links_skal_vaere_0,
  (SELECT count(*) FROM fusion9_konflikt) AS konfliktlinks_afhandlet;

-- Kontrol 2b: evt. tilbageblevne taber-medlemmer (URL-konflikt) til manuel review
SELECT p.id, p.name, p.volume_ml, p.abv
FROM products p
JOIN fusion9_members m ON m.id = p.id
JOIN fusion9_keeper k USING (kname, kvol, kabv)
WHERE p.id <> k.keeper_id;

COMMIT;
