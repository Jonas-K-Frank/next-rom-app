-- ============================================================
-- Kj&S PDP-REPARATION (2026-12-13)
--
-- Kilde: frisk re-scrape med PDP-berigelse
-- (scripts/import/kjaersommerfeldt_pdp_data.tsv + _import.sql).
-- Matcher på produkt-URL — INGEN re-import (navne er kuraterede).
--
-- Indhold:
--  1) volume_ml, abv, brand, country til alle Kj&S-rækker fra TSV'en
--  2) Navnerensning: 4 fattige/typoede navne
--  3) Fusion: Matusalem Solera 7 (Kj&S) + Ron Matusalem Solera 7
--     (Whisky.dk) — samme flaske, 70 cl/40 %
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 1) Data-reparation fra PDP-berigelse (53 rækker; UPDATE rammer
--    kun produkter, hvis link-URL matcher — land sættes kun når
--    butikken har angivet det)
-- ------------------------------------------------------------
WITH pdp(url, brand, land, vol_cl, abv) AS (VALUES
('https://www.kjaersommerfeldt.dk/spiritus/rom/braunstein-danica-rum/p-1005612/','Braunstein','',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/old-st-croix-danish-navy-rum-vestindien/p-1005010/','Old St. Croix','Trinidad og Tobago',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/enghaven-oak-aged-rom/p-1023304/','Enghaven','',50.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/navy-island-jamaica-xo-reserve-rum/p-1021130/','Navy Island','Jamaica',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/old-st-croix-danish-navy-frogmann-rum-vestindien/p-1007438/','Old St. Croix','Trinidad og Tobago',70.0,60.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/el-dorado-15-yo-rum/p-1017057/','El Dorado','Guyana',70.0,43.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/planteray-xo-20th-anniversary-rum/p-1000349/','Planteray','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/anguilla-rhums-ltd-pyrat-xo-reserve-diplomatic-planters-anguilla/p-1002193/','Anguilla Rhums LTD.','Guatemala',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bumbu-xo/p-1029168/','Bumbu','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/old-bert-kingston-spiced-recioe-no-140/p-1028315/','Old Bert','Jamaica',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/baracuda-gold-rom/p-1026145/','baracuda','Venezuela',70.0,38.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/pitu-cachaca/p-1013432/','Pitu','Brasilien',70.0,38.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bacardi-razz-rum/p-1013222/','Bacardi','Puerto Rico',70.0,32.0),
('https://www.kjaersommerfeldt.dk/tilbud-og-maengdepris/alle/ron-matusalem-7-solera/p-1027688/','Ron Matusalem','Dominikanske Republik',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/cana-mistica-reserva-40/p-1030038/','Cana Mistica','Trinidad og Tobago',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/1731-fine-rare-venezuela-8-yo-rum/p-1024841/','1731 Fine & Rare','Barbados',70.0,46.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/belizean-blue-signature-blend-rum/p-1024722/','Belizean Blue','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/austrian-empire-navy-rum-solera-18-yo/p-1018106/','Austrian Empire','Dominikanske Republik',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/el-dorado-12-yo-rum/p-1017056/','El Dorado','Guyana',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/mount-gay-eclipse-rum/p-1013211/','Mount Gay','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/havana-club-anejo-7-yo-rum/p-1013204/','Havana Club','Cuba',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/ron-zacapa-23-solera-gran-reserva/p-1013196/','Ron Zacapa','Guatemala',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/wray-nephew-overproof-rum/p-1009616/','Wray & Nephew','Jamaica',70.0,63.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bacardi-anejo-cuatro-4-yo/p-1009577/','Bacardi','Puerto Rico',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/austrian-empire-reserve-rum/p-1008939/','Austrian Empire','Dominikanske Republik',70.0,40.0),
('https://www.kjaersommerfeldt.dk/lande/guyana/albert-michler-single-cask-108-2010-demerara/p-1032057/','Albert Michler','Guyana',70.0,61.0),
('https://www.kjaersommerfeldt.dk/lande/jamaica/old-bert-classic-spiced-40/p-1032052/','Old Bert','Jamaica',70.0,40.0),
('https://www.kjaersommerfeldt.dk/lande/jamaica/navy-island-sauternes-cask-finish-jamaica/p-1031782/','Navy Island','Jamaica',70.0,46.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/old-bert-winter-spiced-recipe-no-130/p-1030039/','Old Bert','Jamaica',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bumbu-the-original/p-1029167/','Bumbu','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/nordic-etoh-organic-white-rum/p-1028109/','Nordic EtOH','',70.0,42.0),
('https://www.kjaersommerfeldt.dk/lande/caribien/bornholmer-rocky-island-373-oak-aged-rum/p-1027933/','Bornholmer','Caribien',70.0,37.5),
('https://www.kjaersommerfeldt.dk/aargange/na/1731-fine-rare-guatemala-gran-reserva-46/p-1026519/','1731 Fine & Rare','Panama',70.0,46.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/baracuda-silver-rom/p-1026144/','baracuda','Venezuela',70.0,38.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/ron-espero-ultimo-rum/p-1021125/','Ron Espero','Dominikanske Republik',70.0,42.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/planteray-pineapple-rum/p-1019566/','Planteray','Barbados',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/appleton-estate-signature-blend/p-1006948/','Appleton Estate','Jamaica',70.0,43.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/goslings-black-seal-151-proof/p-1005931/','Goslings','Bermuda',70.0,75.5),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bacardi-oro-rum/p-1004824/','Bacardi','Puerto Rico',70.0,37.5),
('https://www.kjaersommerfeldt.dk/spiritus/rom/ron-centenario-fundacion-20-yo/p-1003108/','Ron Centenario','Costa Rica',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/el-dorado-21-yo-rum/p-1002522/','El Dorado','Guyana',70.0,43.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/diplomatico-reserva-exclusiva-rum/p-1002192/','Diplomatico','Venezuela',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/goslings-black-seal/p-1002150/','Goslings','Bermuda',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/ypioca-prata-cachaca/p-1002083/','Ypioca','Brasilien',70.0,38.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/brugal-1888-rum/p-1002000/','Brugal','Dominikanske Republik',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/angostura-1919-rom-trinidad/p-1001802/','Angostura','Venezuela',70.0,40.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/havana-club-seleccio-de-maestros-rum/p-1001762/','Havana Club','Cuba',70.0,45.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/oskar-davidsen-solbaer-rom-21/p-1001382/','Oskar Davidsen','Jamaica',70.0,21.0),
('https://www.kjaersommerfeldt.dk/spiritus/rom/havana-club-anejo-3-yo-rum/p-1000481/','Havana Club','Cuba',70.0,37.5),
('https://www.kjaersommerfeldt.dk/spiritus/rom/bacardi-grand-reserva-diez-rum-10-yo/p-1022643/','Bacardi','Puerto Rico',70.0,40.0)
)
UPDATE products p
SET volume_ml = v.vol_cl * 10,
    abv = v.abv,
    brand = v.brand,
    country = COALESCE(NULLIF(v.land, ''), p.country)
FROM pdp v
WHERE EXISTS (SELECT 1 FROM product_retailer_links l
              WHERE l.product_id = p.id AND l.product_url = v.url);

-- ------------------------------------------------------------
-- 2) Navnerensning: fattige navne uden brand + én typo
-- ------------------------------------------------------------
UPDATE products SET name = 'Ron Matusalem 7 Solera'
WHERE id = 'bf682bf4-4e45-44ad-9fee-cdb4306ec8fc';  -- var: 7 Solera

UPDATE products SET name = '1731 Fine Rare Guatemala Gran Reserva 46'
WHERE id = '2374656a-fab7-430f-b452-8b2feb7154a8';  -- var: Guatemala Gran Reserva - 46%

UPDATE products SET name = 'Albert Michler Single Cask 108 2010 Demerara'
WHERE id = '25b0ce8b-53f5-4e9e-aa50-e5e0b5a63709';  -- var: Single Cask #108 - 2010 Demerara

UPDATE products SET name = 'Old Bert Kingston Spiced Recipe No 140'
WHERE id = '9c8a1982-cbd5-4cf5-be4f-66a3cc98d423';  -- var: …Spiced Recioe No 140 (typo)

-- ------------------------------------------------------------
-- 3) Fusion: Matusalem Solera 7 — Kj&S (keeper) + Whisky.dk (taber)
--    Samme flaske: 70 cl, 40 %. Keeper = Kj&S-rækken (nu med brand,
--    land, ABV, rent navn og billede). Whisky.dk-link + prishistorik
--    flyttes til keeperen; taber-rækken slettes.
-- ------------------------------------------------------------
UPDATE product_retailer_links
SET product_id = 'bf682bf4-4e45-44ad-9fee-cdb4306ec8fc'
WHERE product_id = '4aec69ad-61bd-41d3-92bc-9cd04d2319bd';

DELETE FROM products
WHERE id = '4aec69ad-61bd-41d3-92bc-9cd04d2319bd';

-- ------------------------------------------------------------
-- Kontrol
-- ------------------------------------------------------------
-- (a) Kj&S uden volumen skal nu være ~0
SELECT count(*) AS kjs_uden_volumen
FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = 'Kjær & Sommerfeldt' AND p.volume_ml IS NULL;

-- (b) Fusionen: keeperen skal have 2 forhandlere, og taberen er væk
SELECT p.name, count(DISTINCT l.retailer_id) AS forhandlere
FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
WHERE p.id = 'bf682bf4-4e45-44ad-9fee-cdb4306ec8fc'
GROUP BY p.name;

SELECT count(*) AS taber_skal_vaere_0
FROM products WHERE id = '4aec69ad-61bd-41d3-92bc-9cd04d2319bd';

-- (c) Ingen dvæende links
SELECT count(*) AS dvaende_links
FROM product_retailer_links l
LEFT JOIN prices pr ON pr.link_id = l.id
WHERE pr.id IS NULL;

COMMIT;
