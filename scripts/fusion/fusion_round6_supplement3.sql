-- ============================================================
-- FUSIONSRUNDE 6, SUPPLEMENT 3 — El Dorado-styltere (Rare
-- Collection, Last Cask, Blended-in-the-Barrel + alders-rest)
-- (2026-12-12, fundet via fuld El Dorado-gennemgang efter at to
--  cachede Kj&S-PDP'er afslørede fusionens blinde plet: produkter
--  med lange navnevarianter, som hverken auto-nøglen, pg_trgm,
--  år-ords- eller kerne-querien kunne matche)
--
-- Jonas-princippet: VED TVIVL INGEN FUSION. Alle 14 klynger
-- godkendt af Jonas 2026-12-12.
--
-- SAMT I SAMME TRANSAKTION:
--  * ABV-rettelse: Spitus "El Dorado 2008 Uitvlugt Enmore" har
--    ABV 100.0 (parser-fejl) — rettes til 47.4 (bekræftet af
--    Rombo + Juuls) FØR klyngebygning.
--  * Sletning: "El Dorado Rum The Collection 3x35 cl." (Vin Med
--    Mere) = multi-flaske-pakke, sneg ind før common.py-filtret
--    — "vi er et katalog for HELE FLASKER".
--
-- AFVIST (til journalen): ingen — de øvrige El Dorado-rækker
-- (Albion 2004, Plinth 12/15/21, gaveæske, The Collection) er
-- korrekt adskilte produkter.
--
-- Teknik: KONFLIKT-MODEL v2 (ét link pr. klynge+butik) arvet.
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek — ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

-- ABV-rettelse FØR fusionen (parser-fejl hos Spitus: 100.0)
UPDATE products
SET abv = 47.4
WHERE id = 'f75a7fa8-aff0-4355-9c51-47335e65ae76'
  AND abv = 100.0;  -- vagt: kun hvis den stadig er fejlbehæftet

CREATE TEMP TABLE fusion6u_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- Multi-flaske-sletning (prices → links → product)
DELETE FROM prices pr
USING product_retailer_links l
WHERE pr.link_id = l.id
  AND l.product_id = '96c9a4ec-8778-465d-99ff-45a438f45086';

DELETE FROM product_retailer_links l
WHERE l.product_id = '96c9a4ec-8778-465d-99ff-45a438f45086';

DELETE FROM products
WHERE id = '96c9a4ec-8778-465d-99ff-45a438f45086';

-- ============ GODKENDTE KLYNGER (cluster, medlem) ============
CREATE TEMP TABLE fusion6u_clusters (c text, m uuid);
INSERT INTO fusion6u_clusters (c, m) VALUES
-- El Dorado 3 (standard hvid 3-årig)
('el_dorado_3_rest', '05c16266-30ab-490d-9f85-922b92b9d862'), -- 3 År (keeper, Juuls/Rombo/Whiskyeksperten)
('el_dorado_3_rest', '24a53fa4-3d2e-4e87-ab39-ba01061a88cc'), -- 3 års Rom (Vinhuset, vol 0)
('el_dorado_3_rest', '8cf16ba0-b97d-424d-a493-8be4843062de'), -- 3 YO White Rum FL 70 (Barlife)
-- El Dorado 8
('el_dorado_8_rest', '35a44246-9c70-41e0-ab07-4765870b23fb'), -- 8 years (keeper, Juuls/Rombo/Whiskyeksperten)
('el_dorado_8_rest', 'ac60155b-a4e3-4e8b-b43f-bb3d09f05fa3'), -- 8 år Cask Aged Guyana Rom (Whisky.dk)
('el_dorado_8_rest', '026d7859-64d2-477c-884c-54207451b7fc'), -- 8 YO Rom 70 cl (Barlife, abv NULL)
-- El Dorado 21 (Special Reserve = standardetiketten)
('el_dorado_21_rest', '13636367-2598-48e7-9ae9-13a28be8391e'), -- 21 År (keeper, 6 butikker)
('el_dorado_21_rest', '74cb3953-b886-4f54-9b23-c6a7b897fc09'), -- 21 Years Old Finest Demerara SPECIAL Reserve (Spitus)
-- El Dorado 25 (1990-vintage, Guyana)
('el_dorado_25_rest', '5493d10f-7cc7-4e17-9d1e-9d0a6a67bda9'), -- 25 years (keeper, Vinhuset/Supervin/Juuls)
('el_dorado_25_rest', '9b0ce859-b486-4dcf-ac69-2de43eadde0b'), -- 25 år Guyana 1990 Rom 43% (Whisky.dk)
('el_dorado_25_rest', 'adbce58e-75b2-4648-8d8e-8b9052b849df'), -- Guyana rom 25 år, 43%. (Kokkens, vol 0)
-- Rare Collection Port Mourant 1999 (5 butikker!)
('rare_pm_1999', '56b15be4-bfe2-4479-94fe-67a773d8c639'), -- PM Demerara RARE Collection 1999 (Spitus, 61.4)
('rare_pm_1999', '8fa9bc3c-f735-4996-9be4-a9b09fec42b7'), -- Rare Collection Port Mourant (Juuls, 61.4)
('rare_pm_1999', '5e02fb43-dc3e-4d86-b187-9aa9ad129c90'), -- Port Morant 1999 Guyana Rom 61,4% (Whisky.dk)
('rare_pm_1999', 'cada70c3-e820-4aa7-bea4-54cc0a34786b'), -- Rare Rum Collection PM 1999 (Dahls, 61.4)
('rare_pm_1999', '18a08005-41b3-4dec-8405-a1bf9872f727'), -- PM 1999 Rare Collection (Kokkens, NULL)
-- Rare Collection Enmore 1993
('rare_enmore_1993', 'da218692-fd4f-45b6-a424-cda689b5ca1e'), -- Rare Collection 1993 Enmore Cask Strength 56,5% (Uhrskov)
('rare_enmore_1993', '8e6c2cd4-94d7-4581-a910-6c6bc8be5e42'), -- Rare Rum Collection Enmore 1993 (Dahls+Kokkens)
-- Rare Collection Versailles 2002
('rare_versailles_2002', '23af323f-44bf-455e-b0eb-7da7b5135acf'), -- Versailles 2002 Guyana Rom 63% (Whisky.dk)
('rare_versailles_2002', '30833a53-89ff-49f5-a412-954b5cb92e81'), -- Rare Rum Collection Versailles 2002 (Dahls+Kokkens)
-- Last Cask Black 1998
('last_cask_black_1998', '03f6d9bf-35f2-4333-97d2-9d145570a32b'), -- Last Cask Black (Juuls, 50.3)
('last_cask_black_1998', 'acb159cc-d79e-44ff-b634-c573a1dc970a'), -- 1998 LAST CASK BLACK (Vin Med Mere, 50.3)
('last_cask_black_1998', 'c12952d9-25b2-4d0a-9685-9108f979d50c'), -- 1998 The Last Casks Black Label (Rombo, 50.3)
-- Last Cask Red 1998
('last_cask_red_1998', '99f02e43-840e-4f1d-8ef4-fc49cf177b39'), -- Last Cask Red (Juuls, 49.1)
('last_cask_red_1998', 'c36abda5-1b08-41f4-9aaa-07e7b98cda9a'), -- 1998 LAST CASK RED (Vin Med Mere, 49.1)
('last_cask_red_1998', '29883fff-1494-4bfc-ac40-b7442497e64f'), -- 1998 The Last Casks Red Label (Rombo, 49.1)
-- Last Cask Gold 2000
('last_cask_gold_2000', '16020887-1fdd-43f3-9e31-69b870c6f7fb'), -- Last Cask Gold (Juuls, 54.4)
('last_cask_gold_2000', '345663fd-a58f-493c-a134-cde7b3685ac4'), -- 2000 LAST CASK GOLD (Vin Med Mere, 54.4)
('last_cask_gold_2000', 'bc280bce-e544-4e62-9c2d-0b4068298930'), -- 2000 The Last Casks Gold Label (Rombo, 54.4)
-- 2008 Uitvlugt Enmore (Spitus-ABV rettet til 47.4 ovenfor)
('uitvlugt_enmore_2008', '264d5367-7c8a-422b-8968-4861f40dc9b9'), -- Rombo, 47.4
('uitvlugt_enmore_2008', '9a122cc1-dd15-47de-a2d4-2a4759c40d8f'), -- Juuls "bottled 2019", 47.4
('uitvlugt_enmore_2008', 'f75a7fa8-aff0-4355-9c51-47335e65ae76'), -- Spitus (abv rettet 100→47.4)
-- 2010 Diamond Port Mourant
('diamond_pm_2010', '73d8f724-3a5e-43d1-a1cb-e38252f2e679'), -- Juuls "btld 2019", 49.1
('diamond_pm_2010', '70dbd8f5-736b-4473-9184-652217d347b2'), -- Rombo BitB, 49.1
('diamond_pm_2010', '77e6563d-8f5d-4e25-8900-4fe879cdb75c'), -- Spitus, 49.1
-- 2010 Port Mourant Uitvlugt
('pm_uitvlugt_2010', '8c7d0bff-f5b0-4809-910c-94ea060d3e1e'), -- Juuls "bottled 2019", 51.0
('pm_uitvlugt_2010', '28cf9706-6b3c-45e5-b7b5-69f2674bd004'), -- Rombo BitB, 51.0
('pm_uitvlugt_2010', 'da6f9e81-8d0d-4a90-a43d-6c089c3d8da4'), -- Spitus, 51.0
-- 2010 Port Mourant Uitvlugt Diamond
('pm_uitvlugt_diamond_2010', '7d3c005f-51ce-43c4-842d-541d35cadf24'), -- Juuls, 49.6
('pm_uitvlugt_diamond_2010', '4dadce17-66a9-400b-b1f5-9cbfbf084212'); -- Rombo BitB, 49.6

-- Verifikation: ABV-afvigere i klyngerne (må gerne være 0 rækker)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion6u_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion6u_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion6u_keeper AS
SELECT c, (
  SELECT m FROM fusion6u_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion6u_clusters) fc;

-- Rapport: klynger + keeper + medlemmer (kontroljournal — 14 rækker)
SELECT k.c AS klynge, kp.name AS keeper_navn, kp.volume_ml, kp.abv,
       count(*) AS medlemmer,
       string_agg(p.name, ' | ' ORDER BY p.name) AS alle_navne
FROM fusion6u_keeper k
JOIN products kp ON kp.id = k.keeper
JOIN fusion6u_clusters fc ON fc.c = k.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
GROUP BY k.c, kp.name, kp.volume_ml, kp.abv
ORDER BY k.c;

-- Backfill: keeper udfylder NULL-volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion6u_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion6u_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL v2: ét link pr. (klynge, butik) ============
CREATE TEMP TABLE fusion6u_loser AS
SELECT ll.c, ll.keeper, ll.link_id, ll.retailer_id, ll.rn,
       (SELECT kl.id FROM product_retailer_links kl
         WHERE kl.product_id = ll.keeper AND kl.retailer_id = ll.retailer_id
         LIMIT 1) AS keeper_link
FROM (SELECT fc.c, k.keeper, l.id AS link_id, l.retailer_id,
             row_number() OVER (PARTITION BY fc.c, l.retailer_id
                                ORDER BY l.id) AS rn
      FROM fusion6u_clusters fc
      JOIN fusion6u_keeper k ON k.c = fc.c
      JOIN products p ON p.id = fc.m AND p.id <> k.keeper
      JOIN product_retailer_links l ON l.product_id = p.id) ll;

CREATE TEMP TABLE fusion6u_target AS
SELECT c, retailer_id, keeper, keeper_link,
       min(link_id::text) FILTER (WHERE rn = 1)::uuid AS canon_link,
       COALESCE(keeper_link, min(link_id::text) FILTER (WHERE rn = 1)::uuid) AS target
FROM fusion6u_loser
GROUP BY c, retailer_id, keeper, keeper_link;

-- 1) Priser fra overskydende taber-links → target (dedupe), links slettes
UPDATE prices pr
SET link_id = t.target
FROM fusion6u_loser ll
JOIN fusion6u_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.link_id <> t.target
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6u_loser ll
JOIN fusion6u_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.link_id <> t.target;

-- 2) Kanoniske taber-links hvor keeperen har eget link: priser → target, slet
UPDATE prices pr
SET link_id = t.target
FROM fusion6u_loser ll
JOIN fusion6u_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6u_loser ll
JOIN fusion6u_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL;

-- 3) Resterende kanoniske links flyttes til keeperen (URL-vagt til sidst)
UPDATE product_retailer_links l
SET product_id = ll.keeper
FROM fusion6u_loser ll
JOIN fusion6u_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NULL
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion6u_clusters fc
JOIN fusion6u_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed
SELECT
  (SELECT produkter FROM fusion6u_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion6u_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM fusion6u_target WHERE keeper_link IS NOT NULL) AS konfliktbutikker_afhandlet,
  (SELECT count(*) FROM fusion6u_target WHERE keeper_link IS NULL) AS links_flyttet_til_keeper,
  (SELECT count(*) FROM products WHERE id = '96c9a4ec-8778-465d-99ff-45a438f45086') AS multicasket_skal_vaere_0,
  (SELECT abv FROM products WHERE id = 'f75a7fa8-aff0-4355-9c51-47335e65ae76') AS spitus_abv_skal_vaere_47_4;

-- Kontrol 2: tilbageblevne tabere (URL-konflikt) — manuel review
SELECT p.id, p.name
FROM products p
JOIN fusion6u_clusters fc ON fc.m = p.id
JOIN fusion6u_keeper k ON k.c = fc.c
WHERE p.id <> k.keeper;

COMMIT;
