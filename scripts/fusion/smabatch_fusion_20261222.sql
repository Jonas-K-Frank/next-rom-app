-- FUSION: Småklynge-batch (2026-12-22): Volbeat, Pusser's x2, Duppy Share,
-- Santos Dumont Heritage, Trois Rivières Cuvée de l'Océan.
-- 12 rækker → 6 produkter. Ingen butiksoverlap → alle links flyttes.

BEGIN;

-- 1) Vagt: alle 12 rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '0740ae29-dca5-47c7-af41-e95bd4cbe723','d42ec819-f24f-43c3-8c82-877b18b62b28',
    '4be8e93c-02c5-4ceb-bc97-b9100f828e87','22645e8e-1c33-49cb-b90c-1fcdfef31d55',
    '3a76015f-3247-4fe7-ad52-62b85c6bfdfd','6c0bee56-64d8-4562-aee2-e4a12679d9ae',
    '8938aeca-d5bb-428c-a918-588d044d4117','a74eb1d0-f750-427e-962e-9734148d5586',
    '6c94984a-878e-455d-8a5f-f24265038ea6','7b6017c7-d171-4bc5-8f04-ba5804497973',
    '275e9526-78f2-46e4-ae5c-11247275b401','a6a2bf2d-b6e2-431f-9912-b40c610ae7cd');
  IF c <> 12 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 12 rækker', c;
  END IF;
END $$;

-- 2) VOLBEAT: keeper 0740ae29 (6 links, 700/40) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '0740ae29-dca5-47c7-af41-e95bd4cbe723'
WHERE product_id = 'd42ec819-f24f-43c3-8c82-877b18b62b28';
DELETE FROM products WHERE id = 'd42ec819-f24f-43c3-8c82-877b18b62b28';
UPDATE products SET name = 'Volbeat Seal The Deal Rum'
WHERE id = '0740ae29-dca5-47c7-af41-e95bd4cbe723';

-- 3) PUSSER'S BLUE LABEL: keeper 4be8e93c (Juuls, 700/40) ← Rombo (abv null)
UPDATE product_retailer_links SET product_id = '4be8e93c-02c5-4ceb-bc97-b9100f828e87'
WHERE product_id = '22645e8e-1c33-49cb-b90c-1fcdfef31d55';
DELETE FROM products WHERE id = '22645e8e-1c33-49cb-b90c-1fcdfef31d55';
UPDATE products SET name = 'Pusser''s Blue Label British Navy Rum'
WHERE id = '4be8e93c-02c5-4ceb-bc97-b9100f828e87';

-- 4) PUSSER'S NIGHT WATCH: keeper 3a76015f (Rombo + Uhrskov, 700/40) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '3a76015f-3247-4fe7-ad52-62b85c6bfdfd'
WHERE product_id = '6c0bee56-64d8-4562-aee2-e4a12679d9ae';
DELETE FROM products WHERE id = '6c0bee56-64d8-4562-aee2-e4a12679d9ae';
UPDATE products SET name = 'Pusser''s Night Watch Black Strap Rum'
WHERE id = '3a76015f-3247-4fe7-ad52-62b85c6bfdfd';

-- 5) DUPPY SHARE: keeper 8938aeca (Whisky.dk, 700/40) ← Andrup (abv null)
UPDATE product_retailer_links SET product_id = '8938aeca-d5bb-428c-a918-588d044d4117'
WHERE product_id = 'a74eb1d0-f750-427e-962e-9734148d5586';
DELETE FROM products WHERE id = 'a74eb1d0-f750-427e-962e-9734148d5586';
UPDATE products SET name = 'The Duppy Share Legacy XO Spiced Rum'
WHERE id = '8938aeca-d5bb-428c-a918-588d044d4117';

-- 6) SANTOS DUMONT HERITAGE: keeper 6c94984a (Supervin, 700/43,8) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '6c94984a-878e-455d-8a5f-f24265038ea6'
WHERE product_id = '7b6017c7-d171-4bc5-8f04-ba5804497973';
DELETE FROM products WHERE id = '7b6017c7-d171-4bc5-8f04-ba5804497973';
UPDATE products SET name = 'Santos Dumont Heritage'
WHERE id = '6c94984a-878e-455d-8a5f-f24265038ea6';

-- 7) TROIS RIVIÈRES CUVÉE DE L'OCÉAN: keeper 275e9526 (Uhrskov + Whiskyeksperten, 700/42) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '275e9526-78f2-46e4-ae5c-11247275b401'
WHERE product_id = 'a6a2bf2d-b6e2-431f-9912-b40c610ae7cd';
DELETE FROM products WHERE id = 'a6a2bf2d-b6e2-431f-9912-b40c610ae7cd';
UPDATE products SET name = 'Trois Rivières Cuvée de l''Océan'
WHERE id = '275e9526-78f2-46e4-ae5c-11247275b401';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 6 keepere — forventede links: Volbeat 7, Blue Label 2, Night Watch 3, Duppy Share 2, Santos Dumont 2, Trois Rivières 3
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN (
--   '0740ae29-dca5-47c7-af41-e95bd4cbe723','4be8e93c-02c5-4ceb-bc97-b9100f828e87',
--   '3a76015f-3247-4fe7-ad52-62b85c6bfdfd','8938aeca-d5bb-428c-a918-588d044d4117',
--   '6c94984a-878e-455d-8a5f-f24265038ea6','275e9526-78f2-46e4-ae5c-11247275b401');

-- K2: ingen retailer to gange på samme af de 6 produkter (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.id IN ('0740ae29-dca5-47c7-af41-e95bd4cbe723','4be8e93c-02c5-4ceb-bc97-b9100f828e87',
--                '3a76015f-3247-4fe7-ad52-62b85c6bfdfd','8938aeca-d5bb-428c-a918-588d044d4117',
--                '6c94984a-878e-455d-8a5f-f24265038ea6','275e9526-78f2-46e4-ae5c-11247275b401')
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'd42ec819-f24f-43c3-8c82-877b18b62b28','22645e8e-1c33-49cb-b90c-1fcdfef31d55',
--   '6c0bee56-64d8-4562-aee2-e4a12679d9ae','a74eb1d0-f750-427e-962e-9734148d5586',
--   '7b6017c7-d171-4bc5-8f04-ba5804497973','a6a2bf2d-b6e2-431f-9912-b40c610ae7cd');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.481 - 6 = 3.475 produkter, 4.512 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
