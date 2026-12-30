-- ============================================================
-- LAG 2: AUTO-FUSION v2 (2026-12-28) — kør efter HVER importrunde
--
-- Rækkefølge (Jonas-godkendt design 2026-12-28):
--   TRIN 1: v2-nøgle-klynger (normalize_name_v2 + volumen + ABV) —
--           som fusion_round9_auto.sql: EKSAKTE nøgler, ingen
--           fortolkning.
--   TRIN 2: fusion_rules — godkendte navnevariant-regler (seed fra
--           runde 5-11's journals + alle fremtidige fangster fra
--           romkat_capture_fusion_rule i manuelle fusions-scripts).
--           Vagter: volumen skal stemme (eller taber NULL), ABV ±0,5
--           (eller NULL) — ellers SPRINGES over og rapporteres.
--           Ved tvivl ingen fusion: regelmatch med vol/ABV-brud er
--           en kandidat, ikke en fusion. Block-regler holder parret
--           fra hinanden og vises som BLOKERET.
--
-- Alt fangst-logik (runde 9/10/12-lærerdomme):
--   * Fuld konfliktmodel v2: ét kanonisk link pr. (klynge, butik);
--     priser flyttes med scraped_at-dedupe; butiks-dedup (K2).
--   * URL-konflikt-vagt: links hvis URL findes på et produkt
--     udenfor klyngen springes over og rapporteres (K3).
--   * Redirect-fangst FØR sletning (romkat_redirects_20261220).
--   * NULL-backfill af keeperens volumen/ABV/billede fra tabere.
--   * Kæde-opløsning: en keeper der selv er taber peger videre til
--     den endelige keeper (ellers: dovende links).
--
-- FORUDSÆTNINGER (kør hvis ikke frisk):
--   UPDATE products SET volume_ml = NULL WHERE volume_ml = 0;  -- h1
--
-- KØRSEL (Jonas, psql — se scripts/run/README.md):
--   psql ... -f scripts/fusion/fusion_auto_v2.sql
-- LÆS HEREFTER: RP1, RP2a (fusioner), RP2b (sprunne regelmatch),
-- RP2c (regler uden winner) og K1-K4. Ved fejl ruller alt tilbage.
--
-- NB: NYE regler opstår IKKE herfra — de kommer fra Jonas'
-- godkendelser i kandidatgennemgangen (capture-funktionen kaldes af
-- de MANUELLE fusions-scripts, inden tabere slettes).
-- ============================================================

BEGIN;

-- Kontrol 0: forudsætninger
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'normalize_name_v2 findes ikke — FORKERT DATABASE? AFBRUDT';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'fusion_rules') THEN
    RAISE EXCEPTION 'fusion_rules findes ikke — kør migrationen 20261228160000 først';
  END IF;
  IF (SELECT count(*) FROM products WHERE volume_ml = 0) > 0 THEN
    RAISE EXCEPTION 'volume_ml = 0 fundet — kør 0-til-NULL-hygiejnen først (PLAYBOOK h1)';
  END IF;
END $$;

CREATE TEMP TABLE fa2_pre AS
SELECT (SELECT count(*) FROM products)               AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

CREATE TABLE IF NOT EXISTS romkat_redirects_20261220 (taber_slug TEXT, keeper_slug TEXT);

-- Regel-nøgler beregnes ÉN gang pr. produkt (regelmatchning er ellers
-- regler x produkter x regexp = for langsomt)
CREATE TEMP TABLE fa2_pkeys AS
SELECT p.id, p.slug, p.name, p.volume_ml, p.abv,
       romkat_rule_key(p.name) AS rkey,
       (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS n_links
FROM products p;

-- Klynger-map: hvert taber-produkt peger på sin keeper
CREATE TEMP TABLE fa2_map (product_id uuid, keeper_id uuid);

-- ============================================================
-- TRIN 1: v2-nøgle-klynger (eksakte nøgler — som runde 9-auto)
-- ============================================================
CREATE TEMP TABLE fa2_t1_keys AS
SELECT id, normalize_name_v2(name) AS kname,
       COALESCE(volume_ml, 0) AS kvol, COALESCE(abv, 0) AS kabv
FROM products;

CREATE TEMP TABLE fa2_t1_keeper AS
SELECT kname, kvol, kabv, min(id::text)::uuid AS keeper_id
FROM fa2_t1_keys
GROUP BY 1, 2, 3
HAVING count(*) > 1;

INSERT INTO fa2_map (product_id, keeper_id)
SELECT k.id, kl.keeper_id
FROM fa2_t1_keys k
JOIN fa2_t1_keeper kl USING (kname, kvol, kabv)
WHERE k.id <> kl.keeper_id;

-- RP1: trin 1-rapport (LÆS ALLE RÆKKER FØR COMMIT)
SELECT kl.kname AS fusionsnavn, kl.kvol AS volumen, kl.kabv AS abv,
       count(*) AS antal_tabere, kl.keeper_id,
       string_agg(p.name, ' | ' ORDER BY p.id::text) AS tabere
FROM fa2_map m
JOIN fa2_t1_keeper kl ON kl.keeper_id = m.keeper_id
JOIN products p ON p.id = m.product_id
GROUP BY kl.kname, kl.kvol, kl.kabv, kl.keeper_id
ORDER BY 3 DESC, 1;

-- ============================================================
-- TRIN 2: fusion_rules — godkendte navnevariant-regler
-- (kører på tilstanden EFTER trin 1-map: allerede fustede tabere er
--  i fa2_map og udelades som regel-tabere her)
-- ============================================================

-- 2a: winner-produkt pr. regel: blandt produkter med winner_key,
--     flest links, derefter ældste id (runde 11 keeper-reglen).
CREATE TEMP TABLE fa2_t2_winner AS
SELECT DISTINCT ON (fr.loser_key) fr.loser_key, w.id AS winner_id, w.slug AS winner_slug
FROM fusion_rules fr
JOIN fa2_pkeys w ON w.rkey = fr.winner_key
WHERE fr.action = 'fuse'
ORDER BY fr.loser_key, w.n_links DESC, w.id::text;

-- 2b: regel-tabere med vol/ABV-vagter og block-tjek
CREATE TEMP TABLE fa2_t2_losers AS
SELECT fr.loser_key, pk.id AS loser_id, pk.slug AS loser_slug,
       pk.name AS loser_name, pk.volume_ml AS loser_vol, pk.abv AS loser_abv,
       w.winner_id, w.winner_slug,
       (pk.volume_ml IS NOT NULL AND wv.volume_ml IS NOT NULL
        AND pk.volume_ml <> wv.volume_ml)     AS vol_brud,
       (pk.abv IS NOT NULL AND wv.abv IS NOT NULL
        AND abs(pk.abv - wv.abv) > 0.5)      AS abv_brud,
       EXISTS (SELECT 1 FROM fusion_rules b
               WHERE b.action = 'block'
                 AND ((b.loser_key = pk.rkey AND b.winner_key = fr.winner_key)
                   OR (b.winner_key = pk.rkey AND b.loser_key = fr.winner_key))) AS blokeret
FROM fusion_rules fr
JOIN fa2_t2_winner w  ON w.loser_key = fr.loser_key
JOIN fa2_pkeys   pk  ON pk.rkey = fr.loser_key
JOIN products    wv  ON wv.id = w.winner_id
WHERE fr.action = 'fuse'
  AND pk.id <> w.winner_id
  AND pk.id NOT IN (SELECT product_id FROM fa2_map);

CREATE TEMP TABLE fa2_t2_apply AS
SELECT * FROM fa2_t2_losers WHERE NOT vol_brud AND NOT abv_brud AND NOT blokeret;

INSERT INTO fa2_map (product_id, keeper_id)
SELECT loser_id, winner_id FROM fa2_t2_apply;

-- Kæde-opløsning (3 niveauer er rigeligt — kæder er korte):
-- en keeper der selv er taber peger videre til den endelige keeper.
UPDATE fa2_map m SET keeper_id = m2.keeper_id
FROM fa2_map m2 WHERE m.keeper_id = m2.product_id;
UPDATE fa2_map m SET keeper_id = m2.keeper_id
FROM fa2_map m2 WHERE m.keeper_id = m2.product_id;
UPDATE fa2_map m SET keeper_id = m2.keeper_id
FROM fa2_map m2 WHERE m.keeper_id = m2.product_id;

-- ingen række må pege på sig selv efter opløsningen
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM fa2_map WHERE product_id = keeper_id) THEN
    RAISE EXCEPTION 'fa2_map: selvhenvendende række efter kæde-opløsning — AFBRUDT';
  END IF;
END $$;

-- RP2a: trin 2-fusioner (LÆS ALLE RÆKKER FØR COMMIT)
SELECT a.loser_key, a.loser_name, a.loser_vol, a.loser_abv,
       a.winner_slug, w.name AS winner_navn, w.volume_ml AS winner_vol, w.abv AS winner_abv
FROM fa2_t2_apply a
JOIN products w ON w.id = a.winner_id
ORDER BY a.loser_key;

-- RP2b: SPRUNGNE regelmatch (Jonas gennemgår: miniaturen/magnumen/
-- batch-varianten der aldrig må fuses, samt block-trufne par)
SELECT l.loser_key, p.name AS taber_navn, p.volume_ml AS taber_vol, p.abv AS taber_abv,
       l.winner_slug,
       CASE WHEN l.blokeret THEN 'BLOKERET af block-regel'
            WHEN l.vol_brud THEN 'VOLUMEN-BRUD'
            ELSE 'ABV-BRUD' END AS aarsag
FROM fa2_t2_losers l
JOIN products p ON p.id = l.loser_id
WHERE l.vol_brud OR l.abv_brud OR l.blokeret
ORDER BY l.loser_key;

-- RP2c: regler uden matchende winner (keeper væk/omdøbt — OK hvis
-- kort liste; keeper-navne er snapshot'er og kan have ændret sig)
SELECT fr.loser_key, fr.winner_key, fr.winner_slug, fr.rule_source
FROM fusion_rules fr
WHERE fr.action = 'fuse'
  AND NOT EXISTS (SELECT 1 FROM fa2_pkeys pk WHERE pk.rkey = fr.winner_key)
ORDER BY fr.winner_slug;

-- ============================================================
-- FÆLLES FUSIONSMASKINE over fa2_map (trin 1 + 2)
-- ============================================================

-- F1: NULL-backfill af keeper-data fra tabere (volume > abv > billede)
UPDATE products k
SET volume_ml = COALESCE(k.volume_ml,  bf.vol),
    abv       = COALESCE(k.abv,       bf.abv),
    image_url = COALESCE(k.image_url, bf.img)
FROM (
  SELECT m.keeper_id,
         max(t.volume_ml) AS vol, max(t.abv) AS abv, max(t.image_url) AS img
  FROM fa2_map m JOIN products t ON t.id = m.product_id
  GROUP BY m.keeper_id
) bf
WHERE k.id = bf.keeper_id
  AND ((k.volume_ml IS NULL AND bf.vol IS NOT NULL)
    OR (k.abv IS NULL AND bf.abv IS NOT NULL)
    OR (k.image_url IS NULL AND bf.img IS NOT NULL));

-- F2: redirect-fangst FØR sletning
INSERT INTO romkat_redirects_20261220 (taber_slug, keeper_slug)
SELECT p.slug, k.slug
FROM fa2_map m
JOIN products p ON p.id = m.product_id
JOIN products k ON k.id = m.keeper_id
ON CONFLICT DO NOTHING;

-- F3: konflikt-links — HELE klyngens link-univers pr. (keeper, butik)
--     (runde 5-lærdom: to TABERE i samme klynge med samme butik sprænger
--     ellers unique-key i F4, når keeperen ikke selv har linket)
--     Kanonisk link = keeperens eget, ellers laveste id i klyngen;
--     alle øvrige links i klyngen for samme butik er tabere.
CREATE TEMP TABLE fa2_konflikt AS
WITH klynge_links AS (
  SELECT m.keeper_id, l.id AS link_id, l.retailer_id, l.product_id
  FROM fa2_map m
  JOIN product_retailer_links l ON l.product_id = m.product_id
  UNION ALL
  SELECT m.keeper_id, l.id, l.retailer_id, l.product_id
  FROM fa2_map m
  JOIN product_retailer_links l ON l.product_id = m.keeper_id
),
kanonisk AS (
  SELECT keeper_id, retailer_id,
         (min((link_id)::text) FILTER (WHERE product_id = keeper_id))::uuid AS keeper_eget,
         (min((link_id)::text))::uuid AS min_id
  FROM klynge_links
  GROUP BY keeper_id, retailer_id
)
SELECT kl.link_id AS taber_link_id, COALESCE(ka.keeper_eget, ka.min_id) AS keeper_link_id
FROM klynge_links kl
JOIN kanonisk ka ON ka.keeper_id = kl.keeper_id AND ka.retailer_id = kl.retailer_id
WHERE kl.link_id <> COALESCE(ka.keeper_eget, ka.min_id);

UPDATE prices p
SET link_id = kon.keeper_link_id
FROM fa2_konflikt kon
WHERE p.link_id = kon.taber_link_id
  AND NOT EXISTS (SELECT 1 FROM prices kp
                  WHERE kp.link_id = kon.keeper_link_id
                    AND kp.scraped_at = p.scraped_at);

DELETE FROM product_retailer_links l
USING fa2_konflikt kon
WHERE l.id = kon.taber_link_id;

-- F4: flyt resterende links til keeper (URL-konflikt-vagt)
UPDATE product_retailer_links l
SET product_id = m.keeper_id
FROM fa2_map m
WHERE l.product_id = m.product_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- F5: slet de nu linkløse taber-produkter
DELETE FROM products p
USING fa2_map m
WHERE p.id = m.product_id
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- ============================================================
-- KONTROLLER
-- ============================================================
-- K1: før/efter-tal + sundhed
SELECT (SELECT produkter FROM fa2_pre) AS produkter_foer,
       (SELECT count(*) FROM products)  AS produkter_efter,
       (SELECT links FROM fa2_pre)      AS links_foer,
       (SELECT count(*) FROM product_retailer_links) AS links_efter,
       (SELECT count(*) FROM product_retailer_links l
        WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_links_skal_vaere_0,
       (SELECT count(*) FROM fa2_konflikt) AS konfliktlinks_afhandlet,
       (SELECT count(*) FROM fa2_map)       AS fusioner_ialt,
       (SELECT count(*) FROM fa2_t2_apply)  AS regelbaserede_fusioner;

-- K2: ingen butik to gange på samme produkt
SELECT p.id, p.name, r.name AS butik, count(*) AS links
FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
JOIN retailers r ON r.id = l.retailer_id
GROUP BY p.id, p.name, r.name
HAVING count(*) > 1
ORDER BY 3 DESC;

-- K3: tilbageblevne taber-medlemmer (URL-konflikt) til manuel review
SELECT p.id, p.slug, p.name, p.volume_ml, p.abv
FROM products p
JOIN fa2_map m ON m.product_id = p.id
WHERE p.id <> m.keeper_id
  AND EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- K4: redirect-afgange klar til next.config.ts (kopiér til journal +
--     indsæt med kollisionstjek mod eksisterende sources!)
SELECT taber_slug, keeper_slug
FROM romkat_redirects_20261220
ORDER BY keeper_slug;

COMMIT;
