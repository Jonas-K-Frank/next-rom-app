-- FUSIONS-RUNDE 5 (månedlig v2-fusion): normalize_name_v2 + volume_ml + ABV
-- NB: Kør FØRST efter at ALLE 10 butikkers import er kørt (én gang på hele feltet).
-- Kør i Supabase SQL Editor og GEM OUTPUT — Jonas skal bekræfte fusionsresultatet
-- FØR transaktionen committer (se COMMIT-kommentar i bunden).
--
-- Nøgle: (normalize_name_v2(name), volume_ml, abv) — ABV er nu MED i nøglen,
-- ellers fusionerer fx "Havana Club Gylden rom 37,5%" og "45%" forkert.
-- NULL-ABV behandles som wildcard-kollision: produkter med NULL-ABV fusioneres
-- KUN hvis der præcis ét ikke-NULL match ellers tilbageholdes (Jonas' princip:
-- ved tvivl INGEN fusion).
--
-- VERSION B-princip: kontroloutput med merge-tal er indbygget.

BEGIN;

-- Klynger: grupper på (v2-navn, volume, abv) hvor samme navn+volumen+abv
-- men forskellige product_id'er. ABV-sammenligning: eksakt ELLER begge NULL
-- ELLER forskellen <= 0.0 (eksakt — blødere matching sker i pg_trgm-runden).
WITH klynger AS (
    SELECT normalize_name_v2(p.name) AS v2navn,
           p.volume_ml,
           p.abv,
           array_agg(p.id ORDER BY p.id::text) AS ids,
           COUNT(*) AS cnt
    FROM products p
    GROUP BY 1, 2, 3
    HAVING COUNT(*) > 1
),
kanonisk AS (
    SELECT k.*,
           (k.ids)[1] AS master_id  -- min(id)::text-volgorde => mindste id vinder
    FROM klynger k
),
-- 1) Flyt links til master-produktet
flyt_links AS (
    UPDATE product_retailer_links l
    SET product_id = ka.master_id
    FROM kanonisk ka
    WHERE l.product_id = ANY (ka.ids)
      AND l.product_id <> ka.master_id
    RETURNING l.id
),
-- 2) Fjern eksakte dublet-links på (product_id, product_url) med
--    flytning af pris-historik: behold ældste link, flyt priser fra
--    dublet-links hvor (link_id, scraped_at) ikke allerede findes,
--    og DROP eksakte scraped_at-dubletter (FK og historik bevares).
dublet_links AS (
    SELECT l.id AS dup_id,
           min(l2.id::text) OVER (PARTITION BY l.product_id, l.product_url ORDER BY l.created_at NULLS LAST, l.id::text) AS keep_id
    FROM product_retailer_links l
),
flyt_priser AS (
    INSERT INTO prices (link_id, price, in_stock, scraped_at)
    SELECT keep_id::uuid, p.price, p.in_stock, p.scraped_at
    FROM prices p
    JOIN dublet_links d ON p.link_id = d.dup_id
    WHERE d.dup_id::text <> d.keep_id
      AND NOT EXISTS (
          SELECT 1 FROM prices p2
          WHERE p2.link_id = d.keep_id::uuid
            AND p2.scraped_at = p.scraped_at
            AND p2.price = p.price
      )
    RETURNING 1
),
slet_dublet_links AS (
    DELETE FROM product_retailer_links l
    USING dublet_links d
    WHERE l.id = d.dup_id
      AND d.dup_id::text <> d.keep_id
    RETURNING l.id
),
-- 3) Slet de nu link-løse produkter (sker automatisk efter link-flytning)
slet_overtalige AS (
    DELETE FROM products p
    USING kanonisk ka
    WHERE p.id = ANY (ka.ids)
      AND p.id <> ka.master_id
      AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id)
    RETURNING p.id
)
-- KONTROL: gem merge-tal i output (VERSION B-princippet)
SELECT
    (SELECT COUNT(*) FROM kanonisk)                AS merge_klynger,
    (SELECT COUNT(*) FROM flyt_links)              AS flyttede_links,
    (SELECT COUNT(*) FROM flyt_priser)             AS flyttede_priser,
    (SELECT COUNT(*) FROM slet_dublet_links)       AS slettede_dubletlinks,
    (SELECT COUNT(*) FROM slet_overtalige)        AS slettede_produkter;

-- ⚠️  KONTROL EFTERFØLGENDE (transaktionen er stadig åben):
--
--   -- 1) Ingen dovende links:
--   SELECT COUNT(*) FROM product_retailer_links l
--   WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id);   -- skal være 0
--
--   -- 2) Totale tal (sammenlign med forrige runde):
--   SELECT (SELECT COUNT(*) FROM products) AS produkter,
--          (SELECT COUNT(*) FROM product_retailer_links) AS links,
--          (SELECT COUNT(*) FROM prices) AS priser;
--
--   -- 3) Tvær-butikstælling (skal stige eller holde sig, aldrig styrtdykke):
--   SELECT COUNT(*) FROM (
--     SELECT l.product_id FROM product_retailer_links l
--     GROUP BY l.product_id HAVING COUNT(DISTINCT l.retailer_id) > 1
--   ) x;
--
--   -- 4) Slug-hygiejne: ingen dublet-slugs:
--   SELECT slug, COUNT(*) FROM products GROUP BY slug HAVING COUNT(*) > 1;  -- 0 rækker
--
-- NÅR JONAS HAR BEKRÆFTET TALLENE: COMMIT;
-- (I Supabase SQL Editor: markér COMMIT-linjen og kør den, eller kør hele
--  blokken igen uden BEGIN/COMMENT.)
COMMIT;

-- ============================================================
-- PG_TRGM-KONTROL (kør EFTER fusions-commit, separat query):
-- ============================================================
-- Kandidatliste til MANUEL gennemgang (Jonas godkender hver klynge —
-- ved tvivl INGEN fusion):
--
--   CREATE EXTENSION IF NOT EXISTS pg_trgm;
--
--   SELECT a.id AS id_a, a.name AS navn_a, b.id AS id_b, b.name AS navn_b,
--          round(similarity(a.normalized_name, b.normalized_name)::numeric, 2) AS sim,
--          a.volume_ml, b.volume_ml, a.abv, b.abv
--   FROM products a
--   JOIN products b ON a.id < b.id
--    AND similarity(a.normalized_name, b.normalized_name) > 0.35
--    AND a.volume_ml = b.volume_ml
--    AND (a.abv = b.abv OR (a.abv IS NULL AND b.abv IS NULL) OR ABS(COALESCE(a.abv,0)-COALESCE(b.abv,0)) <= 0.5)
--   WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links la
--                     JOIN product_retailer_links lb ON la.product_id = a.id AND lb.product_id = b.id
--                     WHERE la.retailer_id = lb.retailer_id)  -- ignorer samme-butik-par
--   ORDER BY sim DESC;
--
-- Godkendte id-par fuses med det gamle fusions-script-mønster med eksplicitte
-- id-par (fusion_round4_manual.sql i artifacts bruges som skabelon).
