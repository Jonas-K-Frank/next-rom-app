-- KOMBINERET FUSION (2026-12-23): HOHW XO Holte-slutstry + Opthimus 21.
-- Erstatter hohw_xo_holte_fusion_20261223.sql + opthimus_21_fusion_20261223.sql
-- (kør KUN dette script af de tre).
--
-- A) HOHW XO: Holte "Hell or High Water Rom" (700/40) = samme XO (Jonas-dom)
--    → ind i keeper 82fc3056 (efterr 5 links) → 6 links.
-- B) OPTHIMUS 21 = TO ÆGTE PRODUKTER (Jonas-etiket):
--    Dominicano 21 År (38%): Spitus 28ca957c (keeper, 700/38) ← Uhrskov d04aac24
--    + Silkevin a318e742 → 3 links.
--    Magna Cum Laude (42,2%): a165fdfe allerede samlet — KUN navne-kuratering.

BEGIN;

-- 1) Vagt: alle 6 rækker i korrekt stand
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '82fc3056-c85e-43f1-bf3f-aacbe27ee228',  -- HOHW XO keeper
    'de52f851-e023-481e-b124-66a99a166316',  -- Holte taber
    '28ca957c-6190-4e4d-829f-3c38620be5c6',  -- Opthimus Dominicano keeper
    'd04aac24-2ee6-4cb2-b679-b3fc6c866e19',  -- Uhrskov taber
    'a318e742-6d49-46a7-88a6-0ef5b675ad70',  -- Silkevin taber
    'a165fdfe-06be-49f2-8dff-f78db1953f92'); -- MCL (navne-UPDATE)
  IF c <> 6 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 6 rækker', c;
  END IF;
END $$;

-- 2) HOHW XO: flyt Holte-linket til keeperen, slet taber
UPDATE product_retailer_links SET product_id = '82fc3056-c85e-43f1-bf3f-aacbe27ee228'
WHERE product_id = 'de52f851-e023-481e-b124-66a99a166316';
DELETE FROM products WHERE id = 'de52f851-e023-481e-b124-66a99a166316';

-- 3) OPTHIMUS DOMINICANO 21 ÅR: flyt Uhrskov + Silkevin til keeperen, slet tabere
UPDATE product_retailer_links SET product_id = '28ca957c-6190-4e4d-829f-3c38620be5c6'
WHERE product_id IN ('d04aac24-2ee6-4cb2-b679-b3fc6c866e19',
                     'a318e742-6d49-46a7-88a6-0ef5b675ad70');
DELETE FROM products WHERE id IN ('d04aac24-2ee6-4cb2-b679-b3fc6c866e19',
                                  'a318e742-6d49-46a7-88a6-0ef5b675ad70');
UPDATE products SET name = 'Opthimus Dominicano 21 År'
WHERE id = '28ca957c-6190-4e4d-829f-3c38620be5c6';

-- 4) OPTHIMUS 21 MAGNA CUM LAUDE: navne-kuratering
UPDATE products SET name = 'Opthimus 21 Magna Cum Laude'
WHERE id = 'a165fdfe-06be-49f2-8dff-f78db1953f92';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de tre berørte produkter — forvent: XO 6 links, Dominicano 3 links, MCL 3 links/42,2%
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN ('82fc3056-c85e-43f1-bf3f-aacbe27ee228',
--   '28ca957c-6190-4e4d-829f-3c38620be5c6','a165fdfe-06be-49f2-8dff-f78db1953f92');

-- K2: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'de52f851-e023-481e-b124-66a99a166316','d04aac24-2ee6-4cb2-b679-b3fc6c866e19',
--   'a318e742-6d49-46a7-88a6-0ef5b675ad70');

-- K3: ingen retailer to gange på de tre produkter (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.id IN ('82fc3056-c85e-43f1-bf3f-aacbe27ee228','28ca957c-6190-4e4d-829f-3c38620be5c6',
--                'a165fdfe-06be-49f2-8dff-f78db1953f92')
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.447 - 3 = 3.444 produkter, 4.507 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
