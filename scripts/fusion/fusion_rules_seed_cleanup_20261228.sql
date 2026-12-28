-- ============================================================
-- LAG 2: SEED-OPRYDNING (2026-12-28) — kør ÉN gang efter
-- fusion_rules_seed_20261228.sql.
--
-- Tre ting:
--   S1: winner_key genberegnes fra keeperens NAVN (slug-stien kan
--       indeholde kollisionssuffixer: 'nation panama 10 3',
--       'diplomatico ... ron antiguo 1' osv. — de er slug-arte-
--       fakt'er, ikke navnedele, og kan aldrig matche et fremtidigt
--       navn). Navne-stien er den kanoniske (matcher import-stien).
--   S2: duplikat-regler fjernes (samme loser_key + winner_key kan
--       opstå efter S1, fx Diplomatico R4-konflikten).
--   S3: Opthimus 25 SCL-konflikten: Jonas' etiket-afgørelse 2026-12
--       — 'Summa Cum Laude'-navnet tilhører den REGULÆRE 38%
--       keeper; reglen mod 45,1%-SCL-produktet slettes. En fremtidig
--       ægte 45,1-SCL-import rammer ABV-vagten (38 vs 45,1) og
--       lander i kandidatrapporten til manuel gennemgang.
--
-- Alt i ÉN transaktion. Læs S1a/S3a-rapporterne (hvad der ændres)
-- i outputtet FØR du accepterer COMMIT — hvis noget ser skævt ud:
-- q ud af pageren + Ctrl+C = fuld rollback, intet ændret.
-- ============================================================

BEGIN;

-- S1a (read-only først): regler hvis winner_key ÆNDRES af navne-fixen
SELECT fr.id, fr.loser_key, fr.winner_key AS glid_noegle,
       romkat_rule_key(p.name) AS ny_noegle, p.name AS keeper_navn
FROM fusion_rules fr
JOIN products p ON p.slug = fr.winner_slug
WHERE fr.rule_source LIKE 'seed:%'
  AND romkat_rule_key(p.name) <> fr.winner_key
ORDER BY fr.loser_key;

-- S1: selve navne-fixen. UPDATE kan ramme unique-constraintet når to
--     regler konvergerer mod samme (loser_key, winner_key) — derfor:
--     (1) kortlæg alle ændringer, (2) slet regler der VILLE kollidere
--     med en eksisterende regel eller med hinanden, (3) opdatér.
CREATE TEMP TABLE s1_map AS
SELECT fr.id, fr.loser_key, pk.rkey AS ny_noegle
FROM fusion_rules fr
JOIN (SELECT slug, romkat_rule_key(name) AS rkey FROM products) pk
  ON pk.slug = fr.winner_slug
WHERE fr.rule_source LIKE 'seed:%'
  AND pk.rkey <> fr.winner_key;

-- slet regler hvis MÅL-nøgle allerede findes på en anden regel
-- med samme loser_key + action (beholder den eksisterende)
DELETE FROM fusion_rules a
USING s1_map ma, fusion_rules b
WHERE ma.id = a.id
  AND a.id <> b.id
  AND a.loser_key = b.loser_key
  AND a.action = b.action
  AND ma.ny_noegle = b.winner_key;

-- slet regler hvis MÅL-nøgle kolliderer med en anden REGELS mål
-- (beholder laveste id)
DELETE FROM fusion_rules a
USING s1_map ma, s1_map mb, fusion_rules b
WHERE ma.id = a.id
  AND mb.id = b.id
  AND a.id > b.id
  AND a.loser_key = b.loser_key
  AND ma.ny_noegle = mb.ny_noegle;

-- nu kan opdateringen ikke ramme constraintet
UPDATE fusion_rules fr
SET winner_key = ma.ny_noegle
FROM s1_map ma
WHERE ma.id = fr.id;

-- S2: dedup efter fixen (beholder ældste række)
DELETE FROM fusion_rules a
USING fusion_rules b
WHERE a.loser_key = b.loser_key
  AND a.winner_key = b.winner_key
  AND a.action = b.action
  AND a.id > b.id;

-- S3a (read-only): de to Opthimus-regler — tjek at S3 rammer den rette
SELECT id, loser_key, winner_key, winner_slug, rule_source
FROM fusion_rules
WHERE loser_key = 'opthimus 25 summa cum laude'
ORDER BY winner_key;

-- S3: slet SCL-rettet reglen ( Jonas' etiket-afgørelse: SCL-navnet
--      tilhører den regulære 38%-flaske; 45,1-SCL er sit eget produkt )
-- Robust form: behold KUN reglen mod den regulære keeper
DELETE FROM fusion_rules
WHERE loser_key = 'opthimus 25 summa cum laude'
  AND winner_key <> 'opthimus 25 solera ron artesanal';

-- ============================================================
-- SLUTKONTROLLER
-- ============================================================
-- C1: regnestykke + sunhed
SELECT (SELECT count(*) FROM fusion_rules WHERE action = 'fuse')  AS fuse_regler,
       (SELECT count(*) FROM fusion_rules WHERE action = 'block') AS block_regler,
       (SELECT count(*) FROM fusion_rules fr
        WHERE fr.rule_source LIKE 'seed:%'
          AND NOT EXISTS (SELECT 1 FROM products p
                          WHERE p.slug = fr.winner_slug)) AS regler_uden_keeper_ok_hvis_faa,
       (SELECT count(*) FROM fusion_rules
        WHERE winner_key ~ '(^| )(1|2|3|4|5)$') AS winner_nogler_med_suffix_rest;

-- C2: R4 igen — skal nu være 0 rækker
SELECT loser_key, count(DISTINCT winner_key) AS antal_keepere,
       string_agg(DISTINCT winner_key, ' | ') AS keeper_nogler
FROM fusion_rules
WHERE action = 'fuse'
GROUP BY loser_key
HAVING count(DISTINCT winner_key) > 1;

COMMIT;
