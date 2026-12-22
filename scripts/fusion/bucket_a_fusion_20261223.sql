-- FUSION: Bucket A-batch (2026-12-23): Appleton 21 YO, Barceló Onyx,
-- Eminente Ambar Claro + Reserva, Hampden Pagos Batch 4.
-- 17 rækker → 5 produkter.
-- EMINENTE RESERVA ABV = 41,3 BEKRÆFTET AF JONAS (flaske/PDP-tjek).
-- IKKE RØRT (batch-uklar): Hampden "PAGOS" generisk (9685f213),
-- "Pagos 2023" (8806facc, Vinkyperen), "Pagos Batch 3 2024" (a5824b9d).

BEGIN;

-- 1) Vagt: alle 17 rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '0375e252-b165-4d85-a72b-f2cbc6fa1df2','cb18ed5a-72e1-4e6d-ae56-2a114a1e960f',
    'ce9ab817-25cf-4bff-a5a6-0fe266c4e5f6','c89cf08d-0ab6-446e-b616-5fb68f9ff767',
    'c4730421-7c08-4d45-8446-3521924ec775','b2d484a4-0e08-4932-aa4c-5d844a5c429a',
    '7cde195b-cf57-4bbc-9a23-5500aafdba94','38956292-08ac-4f30-8afa-bf0b44d1f4ff',
    '49915b75-c4e6-4294-b76c-69bfd87f913b','ab29ffb3-8f3c-46a0-9235-c95f811f05df',
    'd3e2679c-7c49-4f9d-9161-f5999d45d2be',
    'e75e7bf5-39e2-46b0-a30f-d6c57502ea9c','548e499c-925f-4f62-84ea-37a1220a61cd',
    '67e09145-5a17-4aef-9b9e-f2527cd287a1',
    '790506d9-1953-459f-ace7-54d2c4941ec9','6dd2a0c8-4753-4dd7-8778-2ad91c0070d5',
    '524bf80a-1dcb-4f2d-9daf-39df254ae98d');
  IF c <> 17 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 17 rækker', c;
  END IF;
END $$;

-- 2) APPLETON ESTATE 21 YEAR OLD: keeper 0375e252 (Juuls, 700/43) ← 5 butikker
UPDATE product_retailer_links SET product_id = '0375e252-b165-4d85-a72b-f2cbc6fa1df2'
WHERE product_id IN ('cb18ed5a-72e1-4e6d-ae56-2a114a1e960f',
                     'ce9ab817-25cf-4bff-a5a6-0fe266c4e5f6',
                     'c89cf08d-0ab6-446e-b616-5fb68f9ff767',
                     'c4730421-7c08-4d45-8446-3521924ec775',
                     'b2d484a4-0e08-4932-aa4c-5d844a5c429a');
DELETE FROM products WHERE id IN (
  'cb18ed5a-72e1-4e6d-ae56-2a114a1e960f','ce9ab817-25cf-4bff-a5a6-0fe266c4e5f6',
  'c89cf08d-0ab6-446e-b616-5fb68f9ff767','c4730421-7c08-4d45-8446-3521924ec775',
  'b2d484a4-0e08-4932-aa4c-5d844a5c429a');
UPDATE products SET name = 'Appleton Estate 21 Year Old'
WHERE id = '0375e252-b165-4d85-a72b-f2cbc6fa1df2';

-- 3) BARCELÓ IMPERIAL ONYX: keeper 7cde195b (Spitus, 700/38) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '7cde195b-cf57-4bbc-9a23-5500aafdba94'
WHERE product_id = '38956292-08ac-4f30-8afa-bf0b44d1f4ff';
DELETE FROM products WHERE id = '38956292-08ac-4f30-8afa-bf0b44d1f4ff';
UPDATE products SET name = 'Ron Barceló Imperial Onyx'
WHERE id = '7cde195b-cf57-4bbc-9a23-5500aafdba94';

-- 4) EMINENTE ÁMBAR CLARO: keeper 49915b75 (Vin Med Mere, 700/40, desc) ← Juuls + Barlife
UPDATE product_retailer_links SET product_id = '49915b75-c4e6-4294-b76c-69bfd87f913b'
WHERE product_id IN ('ab29ffb3-8f3c-46a0-9235-c95f811f05df',
                     'd3e2679c-7c49-4f9d-9161-f5999d45d2be');
DELETE FROM products WHERE id IN ('ab29ffb3-8f3c-46a0-9235-c95f811f05df',
                                  'd3e2679c-7c49-4f9d-9161-f5999d45d2be');
UPDATE products SET name = 'Eminente Ámbar Claro'
WHERE id = '49915b75-c4e6-4294-b76c-69bfd87f913b';

-- 5) EMINENTE RESERVA: keeper e75e7bf5 (Whisky.dk, 700) ← Vinhuset + Barlife
--    ABV = 41,3 (Jonas-bekræftet; Whisky.dks 40% var slødt titel-felt)
UPDATE product_retailer_links SET product_id = 'e75e7bf5-39e2-46b0-a30f-d6c57502ea9c'
WHERE product_id IN ('548e499c-925f-4f62-84ea-37a1220a61cd',
                     '67e09145-5a17-4aef-9b9e-f2527cd287a1');
DELETE FROM products WHERE id IN ('548e499c-925f-4f62-84ea-37a1220a61cd',
                                  '67e09145-5a17-4aef-9b9e-f2527cd287a1');
UPDATE products SET name = 'Eminente Reserva 7 År', abv = 41.3
WHERE id = 'e75e7bf5-39e2-46b0-a30f-d6c57502ea9c';

-- 6) HAMPDEN PAGOS BATCH 4: keeper 790506d9 (Rombo + Uhrskov, 2 links, 700/52)
--    ← Juuls 6dd2a0c8 (link FLYTTES); Juuls 524bf80a = JUULS-DUPLIKAT → link SMIDES
--    (butiks-dedup-præcedensen fra Riise-runden)
UPDATE product_retailer_links SET product_id = '790506d9-1953-459f-ace7-54d2c4941ec9'
WHERE product_id = '6dd2a0c8-4753-4dd7-8778-2ad91c0070d5';
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id = '524bf80a-1dcb-4f2d-9daf-39df254ae98d');
DELETE FROM product_retailer_links WHERE product_id = '524bf80a-1dcb-4f2d-9daf-39df254ae98d';
DELETE FROM products WHERE id IN ('6dd2a0c8-4753-4dd7-8778-2ad91c0070d5',
                                  '524bf80a-1dcb-4f2d-9daf-39df254ae98d');
UPDATE products SET name = 'Hampden Estate Pagos Batch 4'
WHERE id = '790506d9-1953-459f-ace7-54d2c4941ec9';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 5 keepere — forventede links: Appleton 6, Barceló 2, Ámbar Claro 3, Reserva 3, Pagos B4 3
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN (
--   '0375e252-b165-4d85-a72b-f2cbc6fa1df2','7cde195b-cf57-4bbc-9a23-5500aafdba94',
--   '49915b75-c4e6-4294-b76c-69bfd87f913b','e75e7bf5-39e2-46b0-a30f-d6c57502ea9c',
--   '790506d9-1953-459f-ace7-54d2c4941ec9');

-- K2: ingen retailer to gange på samme af de 5 produkter (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.id IN ('0375e252-b165-4d85-a72b-f2cbc6fa1df2','7cde195b-cf57-4bbc-9a23-5500aafdba94',
--                '49915b75-c4e6-4294-b76c-69bfd87f913b','e75e7bf5-39e2-46b0-a30f-d6c57502ea9c',
--                '790506d9-1953-459f-ace7-54d2c4941ec9')
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'cb18ed5a-72e1-4e6d-ae56-2a114a1e960f','ce9ab817-25cf-4bff-a5a6-0fe266c4e5f6',
--   'c89cf08d-0ab6-446e-b616-5fb68f9ff767','c4730421-7c08-4d45-8446-3521924ec775',
--   'b2d484a4-0e08-4932-aa4c-5d844a5c429a','38956292-08ac-4f30-8afa-bf0b44d1f4ff',
--   'ab29ffb3-8f3c-46a0-9235-c95f811f05df','d3e2679c-7c49-4f9d-9161-f5999d45d2be',
--   '548e499c-925f-4f62-84ea-37a1220a61cd','67e09145-5a17-4aef-9b9e-f2527cd287a1',
--   '6dd2a0c8-4753-4dd7-8778-2ad91c0070d5','524bf80a-1dcb-4f2d-9daf-39df254ae98d');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.475 - 12 = 3.463 produkter, 4.512 - 1 = 4.511 links — Juuls-dubletten smidt)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;

-- K6: Hampden-rækkerne urørt (skal give 3: 9685f213, 8806facc, a5824b9d)
-- SELECT count(*) FROM products WHERE id IN (
--   '9685f213-b689-443a-b06f-582d080c6d92','8806facc-e7eb-446e-a49d-4f67bc1d1cbb',
--   'a5824b9d-63cf-44b2-9046-cf64179210c7');
