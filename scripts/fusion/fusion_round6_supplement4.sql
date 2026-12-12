-- ============================================================
-- FUSIONSRUNDE 6, SUPPLEMENT 4 — Kj&S-navnereparation + Planteray
-- XO 20th-familien + Rum Nation Guatemala (2026-12-12)
--
-- FORUDSÆTNING: KjS-navnereparation (kjs_name_repair_20261212.sql)
-- er kørt, og 0-volumener er nulstillet til NULL (ukendt = NULL).
--
-- Jonas-princippet: VED TVIVL INGEN FUSION. Alle 17 klynger
-- godkendt af Jonas 2026-12-12.
--
-- AFVIST (til journalen):
--  * Kj&S "Havana Club Anejo 3 Yo Rum" (ABV ukendt; 37,5% vs 40%
--    uafklaret mellem butikkerne) — holdes separat indtil bekræftet
--  * Diplomatico RE "GB 40%" (HJH — gaveæske-suspekt)
--  * Diplomatico RE gaverør/miniaturer (35cl/5cl)/magnum 3L — separate
--  * Planteray XO 1750-magnum mod 700-standard (korrekt volumen-adskillelse;
--    de TRE magnums fuseres dog indbyrdes)
--  * Planteray XO "FL 75 kasse m/2 glas" (750 ml, tvivl)
--  * PX-varianter mod standard-XO (forskellige produkter, PX fuseres
--    kun med PX)
--
-- Teknik: KONFLIKT-MODEL v2 (ét link pr. klynge+butik) arvet fra
-- supplement 1-3.
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek — ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion6v_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- ============ GODKENDTE KLYNGER (cluster, medlem) ============
CREATE TEMP TABLE fusion6v_clusters (c text, m uuid);
INSERT INTO fusion6v_clusters (c, m) VALUES
-- Appleton Signature Blend (keeper + Rombo-straggler + Kj&S)
('appleton_signature_b', '0c406713-e72b-445d-98e9-6840fff8c8d7'), -- keeper, 5 links
('appleton_signature_b', 'f924f088-2b1d-4060-8db0-1531cb624f36'), -- Appleton Signature Blend Rom (Rombo)
('appleton_signature_b', '58be6308-71e8-4c98-865d-04321cc90c8d'), -- Kj&S
-- Bacardi Añejo Cuatro
('bacardi_cuatro', '76c2ad69-5b3f-409b-8bcb-4124c2034a2e'), -- Vinhuset (abv 40)
('bacardi_cuatro', '20eb861c-b30f-4bfd-9646-aad26f168261'), -- Kj&S
-- Diplomatico Reserva Exclusiva standard 700 (keeper + 3 styltere)
('diplomatico_re_b', '083a6918-231e-45bc-87a8-848f8420a252'), -- keeper "Ron Diplomatico RE Rom 70 cl", 8 links
('diplomatico_re_b', '9eb0494e-94b9-432b-866e-11d0905f02a7'), -- Venezuela Rom 70 cl 40% (Whisky.dk)
('diplomatico_re_b', '782e8f84-6a6b-4b24-a588-27e717bba3e6'), -- Ron Antiguo (Spitus)
('diplomatico_re_b', 'd4251c7c-ae90-42a9-9525-2ce54edb07c4'), -- Kj&S
-- El Dorado 12/15/21 (keepere + Kj&S)
('el_dorado_12_b', '0817f6ae-7f41-4b80-ae89-30e3daceca96'), -- keeper, 10 links
('el_dorado_12_b', 'c13be78d-31ef-4117-b557-922bde9469b1'), -- Kj&S
('el_dorado_15_b', '5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'), -- keeper, 8 links
('el_dorado_15_b', '05b1fa81-eb5c-40d3-9844-1f1d767daf63'), -- Kj&S
('el_dorado_21_b', '13636367-2598-48e7-9ae9-13a28be8391e'), -- keeper, 6 links
('el_dorado_21_b', '03bd8e14-af3a-4e1a-937c-2939e481c710'), -- Kj&S
-- Goslings Black Seal 151 Proof
('goslings_151_b', 'f1c60b17-c761-4721-8f3c-0b1d57db26b5'), -- 700 ml / 75,5%
('goslings_151_b', '2da9aa3b-be86-4975-8553-ccbd534a8b46'), -- Kj&S
-- Mount Gay Eclipse
('mount_gay_eclipse_b', '91f92547-c8fa-4ead-a75e-8ff64678d4fb'), -- keeper
('mount_gay_eclipse_b', '7823d5ae-9ed4-453f-977f-3a90234b72b7'), -- Kj&S
-- Ron Espero Ultimo
('ron_espero_ultimo', 'ff1f3b34-027e-4e38-9c4e-873c75b41c6b'), -- 42%
('ron_espero_ultimo', '165b086b-e6d0-4017-b784-c8c4eed2b1a3'), -- Kj&S
-- Havana Club 7 (keeper + Whisky.dk-straggler + Kj&S)
('havana_club_7_b', '5663c04d-5cd8-49db-8ce4-6665b2c7ee33'), -- keeper, 9 links
('havana_club_7_b', '658da722-fd32-4eb5-b995-eacd99b9429a'), -- "7 år El ron de Cuba" (Whisky.dk)
('havana_club_7_b', '76cdfb31-11e9-4218-bee6-93dd9ebffd83'), -- Kj&S
-- Havana Club 3, 37,5%-varianten (SEPARAT produkt fra 40%-keeperen)
('havana_club_3_375', '2642a60e-617d-4ac1-ae5c-9372bab328ac'), -- HJ Hansen
('havana_club_3_375', '6e8160f8-cafa-43e4-80c0-5122711828cd'), -- Whisky.dk
-- Planteray XO 20th Anniversary, standard 700 ml
('planteray_xo_700', '20f11eb1-3c86-4ec0-a07f-42399441722c'), -- keeper "Plantation Rum BARBADOS XO", 4 links
('planteray_xo_700', '0f70caa5-560e-49d6-9cd6-84b8f7da4857'), -- Vinkyperen
('planteray_xo_700', '1921cee0-7a30-4d89-a26d-c144126b90ac'), -- Whisky.dk
('planteray_xo_700', '3b8ce61e-e662-42f7-bce8-ac4be8929ffa'), -- Andrup Vin
('planteray_xo_700', '08a2f7dd-cfa8-4188-8f3a-b01b4876ef80'), -- Uhrskov (NULL vol, 40%)
('planteray_xo_700', '77fd6c00-31b9-4e9c-84fe-ddfbd3c18083'), -- Kokkens (NULL/NULL)
('planteray_xo_700', '4bba1aeb-4eaa-48f7-84e1-0eedfb65b4c5'), -- Kj&S
('planteray_xo_700', '6e0355cf-3b99-4a45-9ea3-d0f9b7a7e362'), -- Barlife FL 70
-- Planteray XO 20th Anniversary PX Cask Finish
('planteray_px', 'e044e72d-0601-43ab-96f2-c23642111206'), -- keeper, 4 links
('planteray_px', '0cf16c40-49a9-4794-b46b-db14930883bb'), -- Rombo
('planteray_px', '657d9f19-7338-4cd5-8dd1-a6205dc2d62a'), -- Whisky.dk
('planteray_px', 'a322d4e4-13d8-4d7d-967d-b5e88c2fb84a'), -- Vinkyperen
('planteray_px', '92123c61-6edc-40d0-a444-eb6efb66fc61'), -- Uhrskov
-- Planteray XO 20th Anniversary magnum 1750 ml (fuseres INDENBYRGES — adskilt fra 700)
('planteray_magnum', 'afbf33a3-7fa8-49d2-b429-2622ee2d1d8e'), -- Juuls
('planteray_magnum', '5e56a499-9e9f-433d-8c09-130d6b719be5'), -- Rombo
('planteray_magnum', 'cea35c22-7fa9-47c7-a033-d8408ffec9af'), -- Uhrskov
-- Planteray XO 20th Anniversary gaveæske/kasse m/2 glas (samme kit-produkt)
('planteray_gaveaeske', 'a9bdfe35-c538-431d-86d2-60d93ebe1433'), -- Spitus
('planteray_gaveaeske', '106d0e03-1ead-4d8b-8669-0f90752392e6'), -- Vinkyperen
('planteray_gaveaeske', '70a56c56-a491-412e-9b07-794d1d7bc9f3'), -- Spitus gaveæske
('planteray_gaveaeske', 'a55c459f-512c-4869-85c0-182853fc9fbc'), -- Juuls kasse m/2 glas
('planteray_gaveaeske', '08ec14a1-41e6-4907-9726-96089e722689'), -- Rombo Gaveæske m/2 glas
('planteray_gaveaeske', 'b481cf65-4802-4afa-8a40-ae8d2cbbc5d5'), -- HJH inkl. 2 glas
('planteray_gaveaeske', '4bb23694-c5f3-4523-9c6b-5489adc725bd'), -- Uhrskov box +2 glas
-- Planteray XO 20th Anniversary 10 cl-miniatur (par indbyrdes)
('planteray_10cl', '7c65f184-d790-4f6b-bcb9-e711636b6f5a'), -- Juuls
('planteray_10cl', '3f9fc883-322e-4a91-b5cb-05d9945a7023'), -- Uhrskov
-- Rum Nation Guatemala XO 20th Anniversary (decanter-udgaven, 7 varianter)
('rum_nation_guatemala_20', 'fc22decd-3174-4f19-96a8-3891d1186b90'), -- keeper, 2 links
('rum_nation_guatemala_20', '2def8bf2-4da1-45cd-8d1b-d72e121c5147'), -- Silkevin
('rum_nation_guatemala_20', 'fa47c73f-950e-4679-b0ac-042e8c748110'), -- Uhrskov Decanter
('rum_nation_guatemala_20', '82180a4e-e64c-48db-9b40-a06878f4874c'), -- Rombo Decanter
('rum_nation_guatemala_20', 'd1f49cbe-06be-4b34-b517-6447d554b011'), -- Whisky.dk Limited Release
('rum_nation_guatemala_20', 'a3b6d7b7-3b56-40f0-bdc1-880fb38593f2'), -- Andrup "XO 20th Anniversary Guatemala"
('rum_nation_guatemala_20', '6eab2e7d-e46f-4294-8080-1f0bc891b538'); -- Havnens karaffel-flaske

-- Verifikation: ABV-afvigere i klyngerne (må gerne være 0 rækker)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion6v_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion6v_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion6v_keeper AS
SELECT c, (
  SELECT m FROM fusion6v_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion6v_clusters) fc;

-- Rapport: klynger + keeper + medlemmer (kontroljournal — 17 rækker)
SELECT k.c AS klynge, kp.name AS keeper_navn, kp.volume_ml, kp.abv,
       count(*) AS medlemmer,
       string_agg(p.name, ' | ' ORDER BY p.name) AS alle_navne
FROM fusion6v_keeper k
JOIN products kp ON kp.id = k.keeper
JOIN fusion6v_clusters fc ON fc.c = k.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
GROUP BY k.c, kp.name, kp.volume_ml, kp.abv
ORDER BY k.c;

-- Backfill: keeper udfylder NULL-volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion6v_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion6v_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL v2: ét link pr. (klynge, butik) ============
CREATE TEMP TABLE fusion6v_loser AS
SELECT ll.c, ll.keeper, ll.link_id, ll.retailer_id, ll.rn,
       (SELECT kl.id FROM product_retailer_links kl
         WHERE kl.product_id = ll.keeper AND kl.retailer_id = ll.retailer_id
         LIMIT 1) AS keeper_link
FROM (SELECT fc.c, k.keeper, l.id AS link_id, l.retailer_id,
             row_number() OVER (PARTITION BY fc.c, l.retailer_id
                                ORDER BY l.id) AS rn
      FROM fusion6v_clusters fc
      JOIN fusion6v_keeper k ON k.c = fc.c
      JOIN products p ON p.id = fc.m AND p.id <> k.keeper
      JOIN product_retailer_links l ON l.product_id = p.id) ll;

CREATE TEMP TABLE fusion6v_target AS
SELECT c, retailer_id, keeper, keeper_link,
       min(link_id::text) FILTER (WHERE rn = 1)::uuid AS canon_link,
       COALESCE(keeper_link, min(link_id::text) FILTER (WHERE rn = 1)::uuid) AS target
FROM fusion6v_loser
GROUP BY c, retailer_id, keeper, keeper_link;

-- 1) Priser fra overskydende taber-links → target (dedupe), links slettes
UPDATE prices pr
SET link_id = t.target
FROM fusion6v_loser ll
JOIN fusion6v_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.link_id <> t.target
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6v_loser ll
JOIN fusion6v_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.link_id <> t.target;

-- 2) Kanoniske taber-links hvor keeperen har eget link: priser → target, slet
UPDATE prices pr
SET link_id = t.target
FROM fusion6v_loser ll
JOIN fusion6v_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6v_loser ll
JOIN fusion6v_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL;

-- 3) Resterende kanoniske links flyttes til keeperen (URL-vagt til sidst)
UPDATE product_retailer_links l
SET product_id = ll.keeper
FROM fusion6v_loser ll
JOIN fusion6v_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NULL
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion6v_clusters fc
JOIN fusion6v_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed
SELECT
  (SELECT produkter FROM fusion6v_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion6v_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM fusion6v_target WHERE keeper_link IS NOT NULL) AS konfliktbutikker_afhandlet,
  (SELECT count(*) FROM fusion6v_target WHERE keeper_link IS NULL) AS links_flyttet_til_keeper;

-- Kontrol 2: tilbageblevne tabere (URL-konflikt) — manuel review
SELECT p.id, p.name
FROM products p
JOIN fusion6v_clusters fc ON fc.m = p.id
JOIN fusion6v_keeper k ON k.c = fc.c
WHERE p.id <> k.keeper;

COMMIT;
