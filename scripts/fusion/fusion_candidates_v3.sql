-- ============================================================
-- LAG 2: FUSIONS-KANDIDATER v3 (2026-12-28) — kør EFTER
-- fusion_auto_v2.sql i hver månedlig runde. READ-ONLY.
--
-- Jonas-beslutning 2026-12-28: NY auto-fusion ved similarity-tærskel.
-- ALLE kandidater rapporteres til manuel godkendelse i 1-2 runder;
-- hver godkendelse fanges som regel (romkat_capture_fusion_rule i
-- det manuelle fusions-script) og er derefter automatisk for altid.
-- Når mønsteret har vist sig stabilt (typisk efter januar+februar),
-- kan Liste H-eventuelt gøres auto — beslutning tages dengang.
--
-- Udelukker allerede HÅNDTERTE par:
--   * par der fusioneres automatisk (samme v2-nøgle)
--   * par dækket af en fuse-regel (fusion_auto_v2 trin 2 klarer dem)
--   * par dækket af en block-regel (Jonas har afvist dem én gang)
--
-- JONAS' PRINCIP: VED TVIVL INGEN FUSION. Miniaturer (20/35/50 cl),
-- magnum, gaveæsker/kits, batchvarianter, årgangs- og fadfinish-kryds
-- er ALDRIG fusioneret uden PDP-tjek.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pg_trgm;

WITH keys AS (
  SELECT p.id, p.slug, p.name, p.volume_ml, p.abv,
         normalize_name_v2(p.name) AS v2key,
         romkat_rule_key(p.name)  AS rkey
  FROM products p
),
par AS (
  SELECT a.id AS id_a, a.slug AS slug_a, a.name AS navn_a, a.volume_ml AS vol_a, a.abv AS abv_a,
         b.id AS id_b, b.slug AS slug_b, b.name AS navn_b, b.volume_ml AS vol_b, b.abv AS abv_b,
         round(similarity(a.name, b.name)::numeric, 2) AS sim,
         (a.v2key = b.v2key)                            AS samme_v2noegle,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'fuse'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS daekket_af_regel,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'block'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS blokeret
  FROM keys a
  JOIN keys b ON a.id < b.id
    AND COALESCE(a.volume_ml, 0) = COALESCE(b.volume_ml, 0)
    AND (a.abv IS NULL OR b.abv IS NULL OR abs(a.abv - b.abv) <= 0.5)
    AND similarity(a.name, b.name) > 0.35
)
-- ---------- LISTE H: høj similaritet (0,75+) — godkendelses-køen ----------
SELECT id_a, navn_a, vol_a, abv_a, id_b, navn_b, vol_b, abv_b, sim
FROM par
WHERE sim > 0.75 AND NOT samme_v2noegle AND NOT daekket_af_regel AND NOT blokeret
ORDER BY sim DESC, navn_a
LIMIT 300;

-- ---------- LISTE M: mellem (0,35-0,75) — gennemgang efter Liste H ----------
WITH keys AS (
  SELECT p.id, p.name, p.volume_ml, p.abv,
         normalize_name_v2(p.name) AS v2key,
         romkat_rule_key(p.name)  AS rkey
  FROM products p
),
par AS (
  SELECT a.id AS id_a, a.name AS navn_a, a.volume_ml AS vol_a, a.abv AS abv_a,
         b.id AS id_b, b.name AS navn_b, b.volume_ml AS vol_b, b.abv AS abv_b,
         round(similarity(a.name, b.name)::numeric, 2) AS sim,
         (a.v2key = b.v2key) AS samme_v2noegle,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'fuse'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS daekket_af_regel,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'block'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS blokeret
  FROM keys a
  JOIN keys b ON a.id < b.id
    AND COALESCE(a.volume_ml, 0) = COALESCE(b.volume_ml, 0)
    AND (a.abv IS NULL OR b.abv IS NULL OR abs(a.abv - b.abv) <= 0.5)
    AND similarity(a.name, b.name) BETWEEN 0.35 AND 0.75
)
SELECT id_a, navn_a, vol_a, abv_a, id_b, navn_b, vol_b, abv_b, sim
FROM par
WHERE NOT samme_v2noegle AND NOT daekket_af_regel AND NOT blokeret
ORDER BY sim DESC, navn_a
LIMIT 300;

-- ---------- LISTE B: NULL-volumen vs reel volumen (runde 7-bevist model) --
-- butikker uden volumen-spec-felter genplantes her hver runde.
WITH keys AS (
  SELECT p.id, p.name, p.volume_ml, p.abv,
         romkat_rule_key(p.name) AS rkey
  FROM products p
),
par AS (
  SELECT a.id AS id_nullvol, a.name AS navn_nullvol, a.abv AS abv_a,
         b.id AS id_reelvol,  b.name AS navn_reelvol,  b.volume_ml AS vol_b, b.abv AS abv_b,
         round(similarity(a.name, b.name)::numeric, 2) AS sim,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'fuse'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS daekket_af_regel,
         EXISTS (SELECT 1 FROM fusion_rules fr
                 WHERE fr.action = 'block'
                   AND ((fr.loser_key = a.rkey AND fr.winner_key = b.rkey)
                     OR (fr.loser_key = b.rkey AND fr.winner_key = a.rkey))) AS blokeret
  FROM keys a
  JOIN keys b ON a.id <> b.id
    AND (a.volume_ml IS NULL) <> (b.volume_ml IS NULL)
    AND (a.abv IS NULL OR b.abv IS NULL OR abs(a.abv - b.abv) <= 0.5)
    AND similarity(a.name, b.name) > 0.35
)
SELECT id_nullvol, navn_nullvol, abv_a, id_reelvol, navn_reelvol, vol_b, abv_b, sim
FROM par
WHERE NOT daekket_af_regel AND NOT blokeret
ORDER BY sim DESC, navn_nullvol
LIMIT 300;

-- ============================================================
-- EFTER GODKENDELSE (Jonas' afgørelser):
--   * GODKENDT par → byg manuel fusions-script (skabelon: runde 9/10)
--     og kald romkat_capture_fusion_rule(taber_id, keeper_id, 'runde NN')
--     for HVERT par INDEN taber-rækkerne slettes.
--   * AFVIST par → SELECT romkat_capture_block_rule(id_a, id_b, 'runde NN afvist: <grund>')
--     — så vises parret aldrig igen i nogen liste.
-- ============================================================
