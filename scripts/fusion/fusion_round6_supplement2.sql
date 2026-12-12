-- ============================================================
-- FUSIONSRUNDE 6, SUPPLEMENT 2 — oprindelses-ord + Y.O.-varianter
-- (2026-12-12, fundet via kerne-query: Y.O.→years, år-ord og
--  lande-ord strippet før v2-sammenligning)
--
-- Jonas-princippet: VED TVIVL INGEN FUSION. Hver klynge godkendt.
--
-- AFVIST (lande-ordet ER produktdifferentieringen — til journalen):
--  * Cane Island-ø-serien (Barbados/Trinidad/Jamaica, incl. Single
--    Estate og Single Island Blends) — 6 par
--  * London Dock Trinidad vs Jamaica
--  * Smugglers Treasure Jamaica/Barbados/Panama + White Oak-par — 5 par
--
-- Teknik: KONFLIKT-MODEL v2 fra fusion_round6_supplement.sql arvet:
-- ét kanonisk link pr. (klynge, butik) blandt ALLE klyngens links
-- (row_number pr. retailer), priser flyttet med scraped_at-dedupe,
-- overskydende links slettet — ellers 23505 på taber-mod-taber.
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek — ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion6t_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- ============ GODKENDTE KLYNGER (cluster, medlem) ============
CREATE TEMP TABLE fusion6t_clusters (c text, m uuid);
INSERT INTO fusion6t_clusters (c, m) VALUES
('appleton_15_black_river', '990e0b99-b6d3-43fe-bf5a-c19e08088d6e'),
('appleton_15_black_river', 'aba494c5-4091-47a5-a660-2c0c65e5b046'), -- "...Jamaica Rom 70 cl 43%"
('appleton_reserve_8', '6928a866-97e3-4663-8e09-8cba0eb796c9'), -- Reserve 8 Years
('appleton_reserve_8', 'ba52cafe-d691-48d2-b442-ef480e6a9735'), -- Reserve Rum 8 år
('appleton_signature', '0c406713-e72b-445d-98e9-6840fff8c8d7'), -- ...Jamaica Rom 70 cl 40%
('appleton_signature', 'bba2b57f-dbf4-4a73-bdff-b68b8e3fc093'),
('bellamys_oloroso', '0a0c059a-c888-4f47-aedd-b06a043f3942'), -- ...Barbados Rom 70 cl 44,3%
('bellamys_oloroso', '392a75f9-c695-4c32-8233-6e493d47b336'),
('bumbu_xo', '07c8c93b-56ae-4888-be5b-901a6a12531e'), -- ...Barbados Rom 70 cl 40%
('bumbu_xo', '7d50bf37-9a74-445a-8c33-074dac4fb84e'),
('captain_morgan_dark', 'b6a7df91-487e-4ec7-9c6c-97706dae6797'),
('captain_morgan_dark', 'ca1ec28f-fdbb-49d1-8b7e-62e4d8200d78'), -- ...Jamaica Rom 70 cl 40%
('captain_morgan_white', '1dcedc4c-f071-4ca1-b9b2-6e15f21d302e'), -- ...Jamaica Rom 70 cl 37,5%
('captain_morgan_white', '46cf6511-d2c3-46c0-af4e-7f004ace090e'),
('dictador_12', '69941e1c-0748-475b-ae3e-d8b803206181'), -- 12 Y.O.
('dictador_12', 'f2c7a9d4-cd29-4fd5-9d73-415c977c93e2'), -- 12 År
('dictador_20', '28b1322c-c584-4111-99f0-1b4af79e0f3c'), -- 20 År
('dictador_20', '7d202cfb-edd0-4879-bcae-ae33055f9c8b'), -- 20 Y.O
('diplomatico_mantuano', '1ff6a0cb-0dd2-43dc-818a-bb2cfb2b6c63'),
('diplomatico_mantuano', 'e6e205f9-dec5-4750-96cb-d77b29c89a5f'), -- "...Venezuela Rom 70 cl 40%"
-- El Dorado 15: de tre rester + keeperen fra supplementet (5aa25ffe)
('el_dorado_15_rest', '5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'), -- Rum 15 år (keeper fra supplement)
('el_dorado_15_rest', '60614553-239a-4fa1-875e-399233be6ffe'), -- 15 Y.O.
('el_dorado_15_rest', 'bb01abdc-5178-4528-9eb2-be505d3016cf'), -- 15 år Guyana Rom 70 cl 43%
-- El Dorado 5: Guyana-variant + keeperen fra supplementet (47ab2157)
('el_dorado_5_rest', '47ab2157-3480-4a52-ab6b-d52799c9593a'), -- 5 years (keeper fra supplement)
('el_dorado_5_rest', '2b44798e-2a4e-481a-a25d-e6b24acb7e55'), -- 5 år Guyana Rom 40%
('havana_club_7', '5663c04d-5cd8-49db-8ce4-6665b2c7ee33'), -- 7 Års Rom 70 cl
('havana_club_7', '92ddf25b-c22a-45a1-8c25-e2436a5b150e'), -- 7 YO
('malteco_10', '856d31cb-f665-4f44-a12c-5264fa0cbef4'), -- Rum 10 år Panama 40%
('malteco_10', 'ea40053c-f850-4a85-9680-09b8808358ef'), -- 10 Years
('mount_gay_black_barrel', '0f0c1443-22d7-48e0-a587-c94384f92ce5'),
('mount_gay_black_barrel', '97918d0a-9f17-47ec-b6f5-486a8b250b73'), -- "...Barbados Rom 70 cl 43%"
('mount_gay_eclipse', '91f92547-c8fa-4ead-a75e-8ff64678d4fb'),
('mount_gay_eclipse', 'ae8f9930-4386-407a-b026-94192d73ad3c'), -- "...Barbados Rom 70 cl 40%"
('navy_island_xo', '1925f921-cff9-4b82-a672-4b402ebdf5f9'), -- Jamaica Rum XO Reserve
('navy_island_xo', 'f97ca8e8-571e-4e93-8414-66615f3adf47'), -- XO Reserve Rom
('opthimus_mcl_21', '71faff05-9f0c-46c1-a38c-692b213f3e44'), -- "...dominikansk rom 42,2%..."
('opthimus_mcl_21', 'a165fdfe-06be-49f2-8dff-f78db1953f92'),
('opthimus_ms_12', 'c85e45f7-e619-4815-8fa8-ecc02e687433'),
('opthimus_ms_12', 'eddb8466-ae72-4b51-9af5-809bfccbfc83'),
('opthimus_scl_25', '3e48a51a-4d6a-4e56-ae89-4328d8a789f4'),
('opthimus_scl_25', 'db2c58dc-c396-40f6-91e2-2d6ffdb58aa1'),
('pampero_1938', '79ad5d68-3757-4f4e-bc34-294c61ebb8ee'), -- "...Venezuela Rom 40%"
('pampero_1938', 'c55852b7-69c0-485f-87dd-09e06392cc37'),
-- Plantation/Planteray XO 20th Anniversary: 4 varianter (brand-omdøbning, godkendt af Jonas)
('plantation_xo_20', '20f11eb1-3c86-4ec0-a07f-42399441722c'), -- Plantation Rum BARBADOS XO
('plantation_xo_20', '7494517d-a9fe-4520-aef9-5a3f333113e4'), -- Plantation XO 20th
('plantation_xo_20', '3b3b7495-b24c-48c0-b2d6-b69b06dc833b'), -- Planteray XO 20th
('plantation_xo_20', '6723cf71-43fd-486e-a0d1-855239458388'), -- Planteray – Barbados Rum XO
('planteray_grande_reserve', '337f05fb-217b-4f68-ad77-d6ca889c8e44'), -- "...Barbados Rom 40%"
('planteray_grande_reserve', 'd08222a4-0da7-44f0-b955-a81ccfcad112'),
('planteray_hogo_20cl', '82683ece-38a4-48a8-8f5c-5fb3634b4c22'),
('planteray_hogo_20cl', 'c9c1d9f0-c74c-4bea-93df-7f97ed738809'), -- "...Barbados Rum 20 cl"
('planteray_stiggins', '13cea750-1244-4d23-a721-476713619a44'), -- "...Barbados Jamaica Spirit Drink 40%"
('planteray_stiggins', 'ce1f7d40-197c-4d14-af95-90305fa393ab'),
('pussers_british_navy_b', '0d7a867f-0fe9-4472-9cb4-ac631c6798cc'),
('pussers_british_navy_b', '240848bc-8ee0-48ac-9d16-970bbd0f64a9'), -- "...Barbados Rum 40%"
('quorhum_24', '48d68bc5-91e1-4fe4-9da0-8e7c6f1a9751'), -- Orígenes 24 (uden "Years")
('quorhum_24', '5a01d160-6380-4dc2-ab4c-2361a30fb10f'), -- Orígenes 24 Years
('zacapa_23_solera', '363e30bb-d4d1-4a9e-af44-60db5a7f5d72'), -- "Ron zacapa 23 Solera 40%..."
('zacapa_23_solera', 'cde8cda5-201d-499f-b0ba-aed55c2003dc'), -- "...Guatemala Solera Rom 70 cl 40%"
('rum_nation_barbados_8', '576d060a-5bc4-48c6-b991-0acd6902ef22'), -- 8 Y.O.
('rum_nation_barbados_8', '92c4d6d7-ab33-46b7-9e37-91ddfe95ed38'), -- 8 år, 40%
('rum_nation_jamaica_10', '2893675a-17a1-4b31-aa4e-94ee598f8afd'), -- 10 y.o. 2013-2024, 59,9%
('rum_nation_jamaica_10', 'edf55f8f-a751-4bcc-89f6-5a88fca6f204'),
('worthy_park_ser_b', '38fe1a02-f887-497b-8e82-8afe50926859'),
('worthy_park_ser_b', '8bf7bc5d-beca-4f3a-90ab-9f24d02e651c'); -- "...Jamaica Rom 70 cl 45%"

-- Verifikation: ABV-afvigere i klyngerne (må gerne være 0 rækker)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion6t_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion6t_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion6t_keeper AS
SELECT c, (
  SELECT m FROM fusion6t_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion6t_clusters) fc;

-- Rapport: klynger + keeper + medlemmer (kontroljournal — 31 rækker)
SELECT k.c AS klynge, kp.name AS keeper_navn, kp.volume_ml, kp.abv,
       count(*) AS medlemmer,
       string_agg(p.name, ' | ' ORDER BY p.name) AS alle_navne
FROM fusion6t_keeper k
JOIN products kp ON kp.id = k.keeper
JOIN fusion6t_clusters fc ON fc.c = k.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
GROUP BY k.c, kp.name, kp.volume_ml, kp.abv
ORDER BY k.c;

-- Backfill: keeper udfylder NULL-volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion6t_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion6t_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL v2: ét link pr. (klynge, butik) ============
CREATE TEMP TABLE fusion6t_loser AS
SELECT ll.c, ll.keeper, ll.link_id, ll.retailer_id, ll.rn,
       (SELECT kl.id FROM product_retailer_links kl
         WHERE kl.product_id = ll.keeper AND kl.retailer_id = ll.retailer_id
         LIMIT 1) AS keeper_link
FROM (SELECT fc.c, k.keeper, l.id AS link_id, l.retailer_id,
             row_number() OVER (PARTITION BY fc.c, l.retailer_id
                                ORDER BY l.id) AS rn
      FROM fusion6t_clusters fc
      JOIN fusion6t_keeper k ON k.c = fc.c
      JOIN products p ON p.id = fc.m AND p.id <> k.keeper
      JOIN product_retailer_links l ON l.product_id = p.id) ll;

CREATE TEMP TABLE fusion6t_target AS
SELECT c, retailer_id, keeper, keeper_link,
       min(link_id::text) FILTER (WHERE rn = 1)::uuid AS canon_link,
       COALESCE(keeper_link, min(link_id::text) FILTER (WHERE rn = 1)::uuid) AS target
FROM fusion6t_loser
GROUP BY c, retailer_id, keeper, keeper_link;

-- 1) Priser fra overskydende taber-links → target (dedupe), links slettes
UPDATE prices pr
SET link_id = t.target
FROM fusion6t_loser ll
JOIN fusion6t_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.link_id <> t.target
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6t_loser ll
JOIN fusion6t_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.link_id <> t.target;

-- 2) Kanoniske taber-links hvor keeperen har eget link: priser → target, slet
UPDATE prices pr
SET link_id = t.target
FROM fusion6t_loser ll
JOIN fusion6t_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6t_loser ll
JOIN fusion6t_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL;

-- 3) Resterende kanoniske links flyttes til keeperen (URL-vagt til sidst)
UPDATE product_retailer_links l
SET product_id = ll.keeper
FROM fusion6t_loser ll
JOIN fusion6t_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NULL
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion6t_clusters fc
JOIN fusion6t_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed
SELECT
  (SELECT produkter FROM fusion6t_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion6t_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM fusion6t_target WHERE keeper_link IS NOT NULL) AS konfliktbutikker_afhandlet,
  (SELECT count(*) FROM fusion6t_target WHERE keeper_link IS NULL) AS links_flyttet_til_keeper;

-- Kontrol 2: tilbageblevne tabere (URL-konflikt) — manuel review
SELECT p.id, p.name
FROM products p
JOIN fusion6t_clusters fc ON fc.m = p.id
JOIN fusion6t_keeper k ON k.c = fc.c
WHERE p.id <> k.keeper;

COMMIT;
