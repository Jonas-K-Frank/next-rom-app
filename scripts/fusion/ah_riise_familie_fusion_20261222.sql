-- FUSION: A.H. Riise / Old St. Croix-familien — 5 klynger (2026-12-22)
-- A.H. Riise og Old St. Croix er SAMME brand. 15 rækker → 5 produkter.
-- NY PRÆCEDENS: BUTIKS-DEDUP ved fusion — hvis en taber har en butik, keeperen
-- allerede har, Slettes taber-linket (med priser) i stedet for at flyttes,
-- så keeperen ikke får dobbelt-links fra samme butik. Fundet her: Spitus har
-- forskellige sider til samme Very Rare-flaske; Supervin/Spitus har det samme
-- ved Thin Blue Line. Supervins 'Danmark' vs 'Tyskland' er butikkens egen rod
-- (begge sider verificeret: 40 %, 70 cl, samme produkt).

BEGIN;

-- 1) Vagt: alle 15 rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    'a3c21d3d-1945-40ad-9c48-1ed8eb91fe70','eae9cf78-57e0-4084-a249-dd10df25429b',
    '3021c96c-5477-47c7-9ead-d8761a709324',
    'f6315dd4-e10a-4b99-a1ce-567291fdb764','53d5f0f3-a4ae-4d3b-a3ea-b3e7d1c38c16',
    '0a1e49b7-ef72-4991-9ea1-5f2c6ce8f7dc',
    '23e3bff3-0e3a-4066-b909-71abc196cf82','ad565b9a-af7f-49ba-bc5e-6cf70dd2d0a4',
    '526bc578-c6d9-4291-83fa-7ecd2f0a4279','40955118-2064-417a-bdf4-1112e5c44fd7',
    '611b5a77-8733-4e63-8f72-8f414ad3057d','6c371259-ee49-4d02-b69f-aeec23c37fc5',
    '142f6757-cbdd-485f-914b-4b069ea589eb',
    '05da05f8-a1c6-4fbd-a8d2-51085a50579e','c0a0720e-ebe1-4ee2-a5bf-566e5fe405be');
  IF c <> 15 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 15 rækker', c;
  END IF;
END $$;

-- 2) NPU VERY RARE: keeper a3c21d3d (Supervin, Havnens Vin, Spitus; 700/42)
--    Taber eae9cf78: FLYT Rombo + Glud; SMID Spitus-dublet. Taber 3021c96c: Spitus-dublet.
UPDATE product_retailer_links SET product_id = 'a3c21d3d-1945-40ad-9c48-1ed8eb91fe70'
WHERE product_id = 'eae9cf78-57e0-4084-a249-dd10df25429b'
  AND retailer_id NOT IN (SELECT retailer_id FROM product_retailer_links
                          WHERE product_id = 'a3c21d3d-1945-40ad-9c48-1ed8eb91fe70');
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l JOIN retailers r ON r.id = l.retailer_id
  WHERE l.product_id IN ('eae9cf78-57e0-4084-a249-dd10df25429b',
                         '3021c96c-5477-47c7-9ead-d8761a709324'));
DELETE FROM product_retailer_links WHERE product_id IN (
  'eae9cf78-57e0-4084-a249-dd10df25429b','3021c96c-5477-47c7-9ead-d8761a709324');
DELETE FROM products WHERE id IN (
  'eae9cf78-57e0-4084-a249-dd10df25429b','3021c96c-5477-47c7-9ead-d8761a709324');

-- 3) NPU AMBRE D'OR EXCELLENCE: keeper 53d5f0f3 (Rombo, Spitus; 700/42)
--    Taber f6315dd4 (Supervin) og 0a1e49b7 (Barlife) — ingen overlap, flyt begge.
UPDATE product_retailer_links SET product_id = '53d5f0f3-a4ae-4d3b-a3ea-b3e7d1c38c16'
WHERE product_id IN ('f6315dd4-e10a-4b99-a1ce-567291fdb764',
                     '0a1e49b7-ef72-4991-9ea1-5f2c6ce8f7dc');
DELETE FROM products WHERE id IN ('f6315dd4-e10a-4b99-a1ce-567291fdb764',
                                  '0a1e49b7-ef72-4991-9ea1-5f2c6ce8f7dc');
UPDATE products SET name = 'A.H. Riise Non Plus Ultra Ambre d''Or Excellence'
WHERE id = '53d5f0f3-a4ae-4d3b-a3ea-b3e7d1c38c16';

-- 4) XO RESERVE THE THIN BLUE LINE: keeper 23e3bff3 (Supervin, Rombo, Spitus; 700/40)
--    Taber 40955118 (Barlife): FLYT. Taber ad565b9a (Supervin-dublet) og
--    526bc578 (Spitus-dublet): SMID links.
UPDATE product_retailer_links SET product_id = '23e3bff3-0e3a-4066-b909-71abc196cf82'
WHERE product_id = '40955118-2064-417a-bdf4-1112e5c44fd7';
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id IN ('ad565b9a-af7f-49ba-bc5e-6cf70dd2d0a4',
                         '526bc578-c6d9-4291-83fa-7ecd2f0a4279'));
DELETE FROM product_retailer_links WHERE product_id IN (
  'ad565b9a-af7f-49ba-bc5e-6cf70dd2d0a4','526bc578-c6d9-4291-83fa-7ecd2f0a4279');
DELETE FROM products WHERE id IN (
  'ad565b9a-af7f-49ba-bc5e-6cf70dd2d0a4','526bc578-c6d9-4291-83fa-7ecd2f0a4279',
  '40955118-2064-417a-bdf4-1112e5c44fd7');
UPDATE products SET name = 'A.H. Riise XO Reserve The Thin Blue Line'
WHERE id = '23e3bff3-0e3a-4066-b909-71abc196cf82';

-- 5) FROGMAN CONVENTUS RANAE: keeper 611b5a77 (Supervin; 700/60) — brand-canonical
--    navn afgjorde 1-linker-tien. Taber 6c371259 (Rombo) og 142f6757 (Spitus): FLYT.
UPDATE product_retailer_links SET product_id = '611b5a77-8733-4e63-8f72-8f414ad3057d'
WHERE product_id IN ('6c371259-ee49-4d02-b69f-aeec23c37fc5',
                     '142f6757-cbdd-485f-914b-4b069ea589eb');
DELETE FROM products WHERE id IN ('6c371259-ee49-4d02-b69f-aeec23c37fc5',
                                  '142f6757-cbdd-485f-914b-4b069ea589eb');

-- 6) FRIGATE JYLLAND: keeper 05da05f8 (Rombo, Spitus; 700/40). Taber c0a0720e (Barlife): FLYT.
UPDATE product_retailer_links SET product_id = '05da05f8-a1c6-4fbd-a8d2-51085a50579e'
WHERE product_id = 'c0a0720e-ebe1-4ee2-a5bf-566e5fe405be';
DELETE FROM products WHERE id = 'c0a0720e-ebe1-4ee2-a5bf-566e5fe405be';
UPDATE products SET name = 'Old St. Croix Royal Danish Navy Frigate Jylland'
WHERE id = '05da05f8-a1c6-4fbd-a8d2-51085a50579e';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 5 keepere med link-tal og navne
-- Expected: Very Rare 5 (Supervin, Havnens, Spitus, Rombo, Glud) — NB 3021's Spitus-dublet smidt,
--           Ambre d'Or 4 (Rombo, Spitus, Supervin, Barlife),
--           Thin Blue Line 4 (Supervin, Rombo, Spitus, Barlife),
--           Frogman 3 (Supervin, Rombo, Spitus),
--           Frigate Jylland 3 (Rombo, Spitus, Barlife)
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id IN (
--   'a3c21d3d-1945-40ad-9c48-1ed8eb91fe70','53d5f0f3-a4ae-4d3b-a3ea-b3e7d1c38c16',
--   '23e3bff3-0e3a-4066-b909-71abc196cf82','611b5a77-8733-4e63-8f72-8f414ad3057d',
--   '05da05f8-a1c6-4fbd-a8d2-51085a50579e');

-- K2: ingen butik optræder to gange på samme produkt (skal give 0)
-- SELECT p.id, p.name, r.name AS forhandler, count(*) AS antal
-- FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id
-- JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.name ILIKE '%riise%' OR p.name ILIKE '%st. croix%'
-- GROUP BY p.id, p.name, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'eae9cf78-57e0-4084-a249-dd10df25429b','3021c96c-5477-47c7-9ead-d8761a709324',
--   'f6315dd4-e10a-4b99-a1ce-567291fdb764','0a1e49b7-ef72-4991-9ea1-5f2c6ce8f7dc',
--   'ad565b9a-af7f-49ba-bc5e-6cf70dd2d0a4','526bc578-c6d9-4291-83fa-7ecd2f0a4279',
--   '40955118-2064-417a-bdf4-1112e5c44fd7','6c371259-ee49-4d02-b69f-aeec23c37fc5',
--   '142f6757-cbdd-485f-914b-4b069ea589eb','c0a0720e-ebe1-4ee2-a5bf-566e5fe405be');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.505 - 10 = 3.495 produkter; links: 4.516 - 3 dubletter = 4.513)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
