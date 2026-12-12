-- ============================================================
-- FUSIONSRUNDE 6, SUPPLEMENT — "år vs years"-par  (v2)
-- (2026-12-12, fundet via systematisk par-query efter El Dorado 12)
--
-- v2-FIKS: Første kørsel fejlede med 23505 duplicate key på
-- (product_id, retailer_id). Årsag: El Dorado 12-klyngen har to
-- TABER-produkter med link fra samme butik (Foetex på både
-- e71fdb70 og 80ec825b), og keeperen havde ikke selv noget link
-- derfra. Konfliktmodellen i fusion_round6_manual.sql håndterer kun
-- taber-mod-keeper — ikke taber-mod-taber. v2 vælger derfor ÉT link
-- pr. (klynge, butik) blandt ALLE klyngens links (keeper + tabere):
-- det første flyttes til keeperen, priser fra overskydende links
-- overføres med scraped_at-dedupe, hvorefter de slettes.
--
-- BAGGRUND: normalize_name_v2 normaliserer IKKE mellem "år", "års",
-- "years", "year" — samme flaske med forskellige stavinger fik derfor
-- forskellige auto-nøgler. Alle par her er verificeret: samme alder,
-- samme volumen (700 ml), ABV-afvigelse ≤ 0,5.
--
-- Jonas-princippet: VED TVIVL INGEN FUSION. Hver klynge er godkendt.
--
-- AFVIST (bliver IKKE fuseret — til journalen):
--  * El Dorado 12 Y.O. i gaveæske med rom-glas (e38c74a1) — kit-reglen
--  * El Dorado Plinth 12/15/21 Years (a8053c88) — 3-flaskes sæt, 2100 ml
--  * Rum Nation Panama 10 35cl (miniature, tidligere afvist) — de to
--    her fuserede er fuldvare med ukendt volumen
--
-- NB: Løsningen på selve normaliseringsgabet træffes separat —
-- udvidelse af normalize_name_v2 med år-ords-normalisering kræver
-- ny audit-runde.
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek — ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion6s_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- ============ GODKENDTE KLYNGER (cluster, medlem) ============
CREATE TEMP TABLE fusion6s_clusters (c text, m uuid);
INSERT INTO fusion6s_clusters (c, m) VALUES
-- El Dorado 12 (5 medlemmer, inkl. "Guyana"-variant godkendt af Jonas)
('el_dorado_12', '0817f6ae-7f41-4b80-ae89-30e3daceca96'), -- 12 years (Juuls)
('el_dorado_12', 'e71fdb70-28de-46e3-a7da-8a6a4323de4a'), -- 12 års rom (Supervin, Foetex)
('el_dorado_12', '80ec825b-eadb-4284-bd15-e81defdbf8a5'), -- Rum 12 år (6 butikker)
('el_dorado_12', '46ac56fd-fbe6-4a07-af79-2c7afd496e3e'), -- 12 Y.O. (Spitus)
('el_dorado_12', '1a23588a-bf95-4b96-b187-dd1a557471ad'), -- 12 år Guyana Rom 40% (Whisky.dk)
-- El Dorado øvrige aldre (samme alder indbyrdes — aldre fuseres ALDRIG på tværs)
('el_dorado_15', '63a1c2a1-cfe9-4905-ab98-f82dad40f906'), -- 15 years
('el_dorado_15', 'ebda007e-b009-4e74-9793-e1d68573ad41'), -- 15 års rom
('el_dorado_15', '5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'), -- Rum 15 år
('el_dorado_21', '13636367-2598-48e7-9ae9-13a28be8391e'), -- 21 År
('el_dorado_21', '8c0d8164-98be-467b-881b-ddb19fd6c003'), -- 21 years
('el_dorado_25', '5493d10f-7cc7-4e17-9d1e-9d0a6a67bda9'), -- 25 years
('el_dorado_25', 'a810af48-c1b3-4f90-a1d4-676e6823f89c'), -- 25 års rom
('el_dorado_3', '05c16266-30ab-490d-9f85-922b92b9d862'), -- 3 År
('el_dorado_3', '1988938b-6517-4548-a7d7-9c70af04d5cc'), -- 3 years
('el_dorado_5', '47ab2157-3480-4a52-ab6b-d52799c9593a'), -- 5 years
('el_dorado_5', 'c01bc7a7-5369-4142-93c0-8aa6543135d6'), -- 5 År
('el_dorado_8', '35a44246-9c70-41e0-ab07-4765870b23fb'), -- 8 years
('el_dorado_8', '75aecb4c-c9e2-4fe7-bc9a-9b81ec70a90b'), -- 8 År
-- English Harbour 5
('english_harbour_5', 'a7028da2-2533-4ebf-bd6d-f4ee6b10893f'), -- 5 År
('english_harbour_5', 'b359b34e-18c8-4800-b1e9-855e4ca113be'), -- 5 års Rom
-- Hampden Estate 8 (46%)
('hampden_estate_8', '6e1af79b-cdbc-48d7-bc8f-8f5b2e27ebaa'), -- 8 years 46%
('hampden_estate_8', 'd31e7c8b-4658-4c63-836b-16707cac41f1'), -- 8 År Rum
-- New Grove 10
('new_grove_10', '2135ea6e-746b-4da6-af31-1f01d5b2b520'), -- 10 År
('new_grove_10', '888d07e9-d346-4f73-9c32-8fa89ff8425a'), -- 10 Years
-- Pusser's 15
('pussers_15', 'a422738b-69ae-426d-aa83-d262856cbc05'), -- 15 års Rom
('pussers_15', 'd5554474-06f1-4d14-b602-daa64faab46f'), -- 15 År
-- R.L. Seale's 10 (43%)
('rl_seales_10', '21dc7092-66fe-4141-a96f-6ee170303b82'), -- 10 År
('rl_seales_10', '6e9baf41-0765-40b2-bd73-326c574b25e1'), -- 10 års Rom
-- Rum Nation Panama 10 (fuldvare, volumen ukendt hos begge)
('rum_nation_panama_10', '1665d50a-0117-439e-9eb3-ab662661a55d'), -- Panama 10 Years
('rum_nation_panama_10', '1bf6fa66-4d53-437a-ae37-d36b71770a1a'), -- Panama 10 år 40%
-- The Real McCoy 12
('real_mccoy_12', '0dc3670c-58f2-4d29-ae5c-127418eed428'), -- 12 års rom
('real_mccoy_12', 'ca62523a-ef7f-4748-bf53-17379633d132'), -- 12 År
-- Zafra Master Series 30
('zafra_master_30', 'a3a96aaf-025e-4051-af73-a6c59f9fb617'), -- 30 års Rom
('zafra_master_30', 'eee8ce03-0af7-404f-aced-ff435f72d5d9'); -- 30 Years

-- Verifikation: ABV-afvigere i klyngerne (må gerne være 0 rækker)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion6s_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion6s_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion6s_keeper AS
SELECT c, (
  SELECT m FROM fusion6s_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion6s_clusters) fc;

-- Rapport: klynger + keeper + medlemmer (kontroljournal — 15 rækker)
SELECT k.c AS klynge, kp.name AS keeper_navn, kp.volume_ml, kp.abv,
       count(*) AS medlemmer,
       string_agg(p.name, ' | ' ORDER BY p.name) AS alle_navne
FROM fusion6s_keeper k
JOIN products kp ON kp.id = k.keeper
JOIN fusion6s_clusters fc ON fc.c = k.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
GROUP BY k.c, kp.name, kp.volume_ml, kp.abv
ORDER BY k.c;

-- Backfill: keeper udfylder NULL-volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion6s_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion6s_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL v2: ét link pr. (klynge, butik) ============
-- Alle taber-links pr. (klynge, butik) — rn=1 er det "kanoniske",
-- rn>1 er overskydende taber-links fra samme butik.
CREATE TEMP TABLE fusion6s_loser AS
SELECT ll.c, ll.keeper, ll.link_id, ll.retailer_id, ll.rn,
       (SELECT kl.id FROM product_retailer_links kl
         WHERE kl.product_id = ll.keeper AND kl.retailer_id = ll.retailer_id
         LIMIT 1) AS keeper_link
FROM (SELECT fc.c, k.keeper, l.id AS link_id, l.retailer_id,
             row_number() OVER (PARTITION BY fc.c, l.retailer_id
                                ORDER BY l.id) AS rn
      FROM fusion6s_clusters fc
      JOIN fusion6s_keeper k ON k.c = fc.c
      JOIN products p ON p.id = fc.m AND p.id <> k.keeper
      JOIN product_retailer_links l ON l.product_id = p.id) ll;

-- Mål-link pr. (klynge, butik): keeperens eget link hvis findes,
-- ellers det kanoniske taber-link (rn=1) som flyttes til keeperen.
CREATE TEMP TABLE fusion6s_target AS
SELECT c, retailer_id, keeper, keeper_link,
       min(link_id::text) FILTER (WHERE rn = 1)::uuid AS canon_link,
       COALESCE(keeper_link, min(link_id::text) FILTER (WHERE rn = 1)::uuid) AS target
FROM fusion6s_loser
GROUP BY c, retailer_id, keeper, keeper_link;

-- 1) Priser fra OVERSKYDENDE taber-links (rn>1) overføres til target,
--    med scraped_at-dedupe, hvorefter links slettes.
UPDATE prices pr
SET link_id = t.target
FROM fusion6s_loser ll
JOIN fusion6s_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.link_id <> t.target
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6s_loser ll
JOIN fusion6s_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.link_id <> t.target;

-- 2) Kanoniske taber-links (rn=1) hvor keeperen har eget link fra
--    butikken: priser overføres (dedupe), taber-link slettes.
UPDATE prices pr
SET link_id = t.target
FROM fusion6s_loser ll
JOIN fusion6s_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6s_loser ll
JOIN fusion6s_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL;

-- 3) Resterende kanoniske taber-links (keeperen har IKKE link fra
--    butikken): flyt til keeperen — med URL-konflikt-vagt (link hvis
--    product_url allerede findes på andet produkt springes over og
--    rapporteres til sidst).
UPDATE product_retailer_links l
SET product_id = ll.keeper
FROM fusion6s_loser ll
JOIN fusion6s_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NULL
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion6s_clusters fc
JOIN fusion6s_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed
SELECT
  (SELECT produkter FROM fusion6s_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion6s_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM fusion6s_target WHERE keeper_link IS NOT NULL) AS konfliktbutikker_afhandlet,
  (SELECT count(*) FROM fusion6s_target WHERE keeper_link IS NULL) AS links_flyttet_til_keeper;

-- Kontrol 2: tilbageblevne tabere (URL-konflikt) — manuel review
SELECT p.id, p.name
FROM products p
JOIN fusion6s_clusters fc ON fc.m = p.id
JOIN fusion6s_keeper k ON k.c = fc.c
WHERE p.id <> k.keeper;

COMMIT;
