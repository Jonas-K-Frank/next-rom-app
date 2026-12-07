-- ============================================================
-- FUSIONSRUNDE 5 (auto) — nøgle: normalize_name_v2(name) + COALESCE(volume_ml,0) + COALESCE(abv,0)
-- Kør i Supabase SQL Editor. Kører i transaktion med selvdiagnosticerende
-- kontroloutput (VERSION B-princippet fra runde 3).
--
-- Lærdomme indbygget:
--  * products.normalized_name er V1 — normalize_name_v2() kaldes LIVE.
--  * NULL-volumen (nøgle 0) fuserer KUN med andre NULL — 0-vs-700-par
--    klares manuelt via fusion_round5_candidates.sql (Jonas godkender).
--  * Priser flyttes IKKE — de hænger på links, som flyttes. Historik
--    bevares automatisk.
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
CREATE TEMP TABLE fusion5_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- Klynger: alle produkter der deler (v2-navn, volumen, abv) med mindst ét andet
CREATE TEMP TABLE fusion5_members AS
WITH keys AS (
  SELECT id, name, volume_ml, abv,
         normalize_name_v2(name) AS kname,
         COALESCE(volume_ml, 0)   AS kvol,
         COALESCE(abv, 0)         AS kabv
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

-- Keeper pr. klynge = mindste id (stabil konvention fra tidligere runder)
CREATE TEMP TABLE fusion5_keeper AS
SELECT kname, kvol, kabv, min(id::text)::uuid AS keeper_id
FROM fusion5_members
GROUP BY 1, 2, 3;

-- Rapport pr. klynge (til Jonas' kontroljournal)
SELECT m.kname AS fusionsnavn, m.kvol AS volumen, m.kabv AS abv,
       m.klynge_stoerrelse AS antal_produkter,
       k.keeper_id,
       string_agg(p.name, ' | ' ORDER BY p.id::text) AS medlemmer
FROM fusion5_members m
JOIN fusion5_keeper k USING (kname, kvol, kabv)
JOIN products p ON p.id = m.id
GROUP BY m.kname, m.kvol, m.kabv, m.klynge_stoerrelse, k.keeper_id
ORDER BY m.klynge_stoerrelse DESC, m.kname;

-- 1) Flyt links til keeper (kun hvor de ikke allerede står rigtigt)
UPDATE product_retailer_links l
SET product_id = k.keeper_id
FROM fusion5_members m
JOIN fusion5_keeper k USING (kname, kvol, kabv)
WHERE l.product_id = m.id
  AND l.product_id <> k.keeper_id;

-- 2) Slet de nu linkløse taber-produkter
DELETE FROM products p
USING fusion5_members m
JOIN fusion5_keeper k USING (kname, kvol, kabv)
WHERE p.id = m.id
  AND p.id <> k.keeper_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol 2: efter-tal + sundhedstjek
SELECT
  (SELECT produkter FROM fusion5_pre)  AS produkter_foer,
  (SELECT count(*) FROM products)      AS produkter_efter,
  (SELECT produkter_foer - produkter_efter FROM (
     SELECT (SELECT produkter FROM fusion5_pre) AS produkter_foer,
            (SELECT count(*) FROM products)    AS produkter_efter
  ) x)                                 AS produkter_fuseret,
  (SELECT links FROM fusion5_pre)      AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_links_skal_vaere_0;

COMMIT;
