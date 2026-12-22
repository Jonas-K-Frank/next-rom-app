-- FUSION: Bucket B sikre klynger (2026-12-23): Renegade Dunfermline Pot/Column,
-- Opthimus 25 Solera Oporto, HOHW XO + Spiced, Bombarda Falconet.
-- 17 rækker → 5 produkter.
-- JONAS-DOM AFVENTES (urørte her): Holte "Hell or High Water Rom" (XO?),
-- Rombo "Spiced Vanilla & Cola" (smagsvariant?), Opthimus 21/25 Cum Laude
-- abv-mystik (38 vs 42,2/45,1 — evt. to produkter: regular + Cum Laude-udgave).
-- BOMBARDA: stativ-varianter fuseret til plain keeper efter gaverør-præcedens
-- (stativ = tilbehør); begge stativ-links er SAME-SHOP-dubletter → smidt.

BEGIN;

-- 1) Vagt: alle 17 rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    'b17cac5a-69ad-41c9-b736-ebe58fa2b418','da851a6b-f177-480b-a802-a6b07643d1bb',
    'd913dede-d970-4737-8124-297b4291e723',
    '56726dde-5d3b-4d87-9deb-769438c6d0fe','18a4c133-27fe-4461-a39e-c4b9e4c5eef7',
    '76ddbfc6-052e-4b56-9f86-d9745abd7513',
    '28ffc106-9f1b-4415-8829-6958aa4b83ba','c5c6e802-b658-4761-9712-70e32ff5abf5',
    'cab645e2-e659-4b8e-9fe0-5ade51960898',
    '82fc3056-c85e-43f1-bf3f-aacbe27ee228','b2a65606-237f-489a-98ab-6b42b28cdde7',
    'df4234c5-246f-467b-beaf-4b4708fbeb8d','0d0a8773-fc47-4fa5-a1d0-1231d1416ad0',
    '3adacf33-936f-49cb-9492-9a4f9499bc28','2273cdd7-01f5-4f5e-9253-e459769ef412',
    'd0a959e7-e9a7-4288-ba7e-dd20df1137cf','ab6bd7c1-c354-443c-9658-fef7894f40d3',
    'c761e0e3-6015-48d5-b664-277c856d05e6');
  IF c <> 18 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 18 rækker', c;
  END IF;
END $$;

-- 2) RENEGADE DUNFERMLINE COLUMN STILL: keeper b17cac5a (Whiskyeksperten, 700/50)
--    ← Rombo + Whisky.dk
UPDATE product_retailer_links SET product_id = 'b17cac5a-69ad-41c9-b736-ebe58fa2b418'
WHERE product_id IN ('da851a6b-f177-480b-a802-a6b07643d1bb',
                     'd913dede-d970-4737-8124-297b4291e723');
DELETE FROM products WHERE id IN ('da851a6b-f177-480b-a802-a6b07643d1bb',
                                  'd913dede-d970-4737-8124-297b4291e723');
UPDATE products SET name = 'Renegade Dunfermline Column Still'
WHERE id = 'b17cac5a-69ad-41c9-b736-ebe58fa2b418';

-- 3) RENEGADE DUNFERMLINE POT STILL: keeper 56726dde (Whiskyeksperten, 700/50)
--    ← Rombo + Whisky.dk
UPDATE product_retailer_links SET product_id = '56726dde-5d3b-4d87-9deb-769438c6d0fe'
WHERE product_id IN ('18a4c133-27fe-4461-a39e-c4b9e4c5eef7',
                     '76ddbfc6-052e-4b56-9f86-d9745abd7513');
DELETE FROM products WHERE id IN ('18a4c133-27fe-4461-a39e-c4b9e4c5eef7',
                                  '76ddbfc6-052e-4b56-9f86-d9745abd7513');
UPDATE products SET name = 'Renegade Dunfermline Pot Still'
WHERE id = '56726dde-5d3b-4d87-9deb-769438c6d0fe';

-- 4) OPTHIMUS 25 SOLERA OPORTO FINISH (43%): keeper 28ffc106 (3 links, vol null→700 beholdes fra tabere)
--    ← Spitus + Rombo
UPDATE product_retailer_links SET product_id = '28ffc106-9f1b-4415-8829-6958aa4b83ba'
WHERE product_id IN ('c5c6e802-b658-4761-9712-70e32ff5abf5',
                     'cab645e2-e659-4b8e-9fe0-5ade51960898');
DELETE FROM products WHERE id IN ('c5c6e802-b658-4761-9712-70e32ff5abf5',
                                  'cab645e2-e659-4b8e-9fe0-5ade51960898');
UPDATE products SET name = 'Opthimus 25 År Solera Oporto Finish', volume_ml = 700
WHERE id = '28ffc106-9f1b-4415-8829-6958aa4b83ba';

-- 5) HOHW XO: keeper 82fc3056 (Juuls + Uhrskov giftpack, 2 links, 700/40)
--    ← Rombo + Whiskyeksperten + Whisky.dk (giftpack = ren emballage, Santiago-præcedens)
UPDATE product_retailer_links SET product_id = '82fc3056-c85e-43f1-bf3f-aacbe27ee228'
WHERE product_id IN ('b2a65606-237f-489a-98ab-6b42b28cdde7',
                     'df4234c5-246f-467b-beaf-4b4708fbeb8d',
                     '0d0a8773-fc47-4fa5-a1d0-1231d1416ad0');
DELETE FROM products WHERE id IN ('b2a65606-237f-489a-98ab-6b42b28cdde7',
                                  'df4234c5-246f-467b-beaf-4b4708fbeb8d',
                                  '0d0a8773-fc47-4fa5-a1d0-1231d1416ad0');
UPDATE products SET name = 'Hell or High Water XO'
WHERE id = '82fc3056-c85e-43f1-bf3f-aacbe27ee228';

-- 6) HOHW SPICED (38%): keeper 3adacf33 (Whisky.dk, 700/38) ← Uhrskov (vol null)
--    ("Spirit Drink" = Whisky.dks juridiske label, samme flaske)
UPDATE product_retailer_links SET product_id = '3adacf33-936f-49cb-9492-9a4f9499bc28'
WHERE product_id = '2273cdd7-01f5-4f5e-9253-e459769ef412';
DELETE FROM products WHERE id = '2273cdd7-01f5-4f5e-9253-e459769ef412';
UPDATE products SET name = 'Hell or High Water Spiced'
WHERE id = '3adacf33-936f-49cb-9492-9a4f9499bc28';

-- 7) BOMBARDA FALCONET DARK 8 ÅR: keeper d0a959e7 (plain, 700/43)
--    ← lyst stativ + sort stativ = SAME-SHOP-dubletter → links SMIDES
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id IN ('ab6bd7c1-c354-443c-9658-fef7894f40d3',
                         'c761e0e3-6015-48d5-b664-277c856d05e6'));
DELETE FROM product_retailer_links WHERE product_id IN (
  'ab6bd7c1-c354-443c-9658-fef7894f40d3','c761e0e3-6015-48d5-b664-277c856d05e6');
DELETE FROM products WHERE id IN ('ab6bd7c1-c354-443c-9658-fef7894f40d3',
                                  'c761e0e3-6015-48d5-b664-277c856d05e6');
UPDATE products SET name = 'Bombarda Falconet Dark 8 År'
WHERE id = 'd0a959e7-e9a7-4288-ba7e-dd20df1137cf';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 5 keepere — forvent: Column 3, Pot 3, Oporto 5, HOHW XO 5, HOHW Spiced 2, Bombarda 1
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN (
--   'b17cac5a-69ad-41c9-b736-ebe58fa2b418','56726dde-5d3b-4d87-9deb-769438c6d0fe',
--   '28ffc106-9f1b-4415-8829-6958aa4b83ba','82fc3056-c85e-43f1-bf3f-aacbe27ee228',
--   '3adacf33-936f-49cb-9492-9a4f9499bc28','d0a959e7-e9a7-4288-ba7e-dd20df1137cf');

-- K2: ingen retailer to gange på de 6 produkter (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.id IN ('b17cac5a-69ad-41c9-b736-ebe58fa2b418','56726dde-5d3b-4d87-9deb-769438c6d0fe',
--                '28ffc106-9f1b-4415-8829-6958aa4b83ba','82fc3056-c85e-43f1-bf3f-aacbe27ee228',
--                '3adacf33-936f-49cb-9492-9a4f9499bc28','d0a959e7-e9a7-4288-ba7e-dd20df1137cf')
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'da851a6b-f177-480b-a802-a6b07643d1bb','d913dede-d970-4737-8124-297b4291e723',
--   '18a4c133-27fe-4461-a39e-c4b9e4c5eef7','76ddbfc6-052e-4b56-9f86-d9745abd7513',
--   'c5c6e802-b658-4761-9712-70e32ff5abf5','cab645e2-e659-4b8e-9fe0-5ade51960898',
--   'b2a65606-237f-489a-98ab-6b42b28cdde7','df4234c5-246f-467b-beaf-4b4708fbeb8d',
--   '0d0a8773-fc47-4fa5-a1d0-1231d1416ad0','2273cdd7-01f5-4f5e-9253-e459769ef412',
--   'ab6bd7c1-c354-443c-9658-fef7894f40d3','c761e0e3-6015-48d5-b664-277c856d05e6');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.459 - 12 = 3.447 produkter, 4.509 - 2 = 4.507 links)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;

-- K6: urørte Jonas-dom-rækker (skal give 9: Holte "Rom", Rombo Vanilla&Cola,
--     Opthimus 21-rækkerne x4, Opthimus 25-rækkerne x3)
-- SELECT count(*) FROM products WHERE id IN (
--   'de52f851-e023-481e-b124-66a99a166316','ca64592c-2117-4e96-ba97-c9b7f1e9390d',
--   '28ca957c-6190-4e4d-829f-3c38620be5c6','d04aac24-2ee6-4cb2-b679-b3fc6c866e19',
--   'a318e742-6d49-46a7-88a6-0ef5b675ad70','a165fdfe-06be-49f2-8dff-f78db1953f92',
--   '4f1aa21e-a936-45ad-a8e3-cd7d60aa645a','1160a7f9-b338-4a3f-b8a6-f527619a25a7',
--   'db2c58dc-c396-40f6-91e2-2d6ffdb58aa1');
