-- FUSION: Emperor-familien (Mauritius, 70 cl) — 2026-12-22
-- 10 rækker → 4 produkter. Ingen butiksoverlap → alle links flyttes.
-- Pape Clément 42% (Private Collection), Heritage 40%, Sherry Finish 40%, Royal Spiced 40%.

BEGIN;

-- 1) Vagt: alle 10 rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '3c3e28a9-be31-4815-bebf-57742a8bb89d','991d7c73-3a54-4002-b080-027285226e48',
    '935c3828-c750-413f-a245-18e6a71e464e','6f3397b8-348b-4177-a99c-39051a52bbf9',
    'b722fcf7-96da-46a4-90dc-b274ecb4de97','4df8d99f-7763-45c6-819d-82c9eb7103c6',
    'ce89c15e-1387-4ddf-b74a-0d5bc4e08cca','ee6af14a-a328-4d77-a95d-1efa046749d4',
    '3dbfcc3e-3ec0-405b-8f1a-c536abf0533f','bf5729b0-1b56-450d-8a8d-ca5eee0f0fbc');
  IF c <> 10 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 10 rækker', c;
  END IF;
END $$;

-- 2) PAPE CLÉMENT: keeper 991d7c73 (Whiskyeksperten, 700/42) ← Spitus + Whisky.dk + Andrup
UPDATE product_retailer_links SET product_id = '991d7c73-3a54-4002-b080-027285226e48'
WHERE product_id IN ('3c3e28a9-be31-4815-bebf-57742a8bb89d',
                     '935c3828-c750-413f-a245-18e6a71e464e',
                     '6f3397b8-348b-4177-a99c-39051a52bbf9');
DELETE FROM products WHERE id IN ('3c3e28a9-be31-4815-bebf-57742a8bb89d',
                                  '935c3828-c750-413f-a245-18e6a71e464e',
                                  '6f3397b8-348b-4177-a99c-39051a52bbf9');
UPDATE products SET name = 'Emperor Private Collection Château Pape Clément Finish'
WHERE id = '991d7c73-3a54-4002-b080-027285226e48';

-- 3) HERITAGE: keeper b722fcf7 (Whisky.dk, 700/40) ← Spitus (abv null)
UPDATE product_retailer_links SET product_id = 'b722fcf7-96da-46a4-90dc-b274ecb4de97'
WHERE product_id = '4df8d99f-7763-45c6-819d-82c9eb7103c6';
DELETE FROM products WHERE id = '4df8d99f-7763-45c6-819d-82c9eb7103c6';
UPDATE products SET name = 'Emperor Rum Heritage'
WHERE id = 'b722fcf7-96da-46a4-90dc-b274ecb4de97';

-- 4) SHERRY FINISH: keeper ce89c15e (Whisky.dk, 700/40) ← Spitus (abv null)
UPDATE product_retailer_links SET product_id = 'ce89c15e-1387-4ddf-b74a-0d5bc4e08cca'
WHERE product_id = 'ee6af14a-a328-4d77-a95d-1efa046749d4';
DELETE FROM products WHERE id = 'ee6af14a-a328-4d77-a95d-1efa046749d4';
UPDATE products SET name = 'Emperor Rum Sherry Finish'
WHERE id = 'ce89c15e-1387-4ddf-b74a-0d5bc4e08cca';

-- 5) ROYAL SPICED: keeper bf5729b0 (Whisky.dk, 700/40) ← Spitus
UPDATE product_retailer_links SET product_id = 'bf5729b0-1b56-450d-8a8d-ca5eee0f0fbc'
WHERE product_id = '3dbfcc3e-3ec0-405b-8f1a-c536abf0533f';
DELETE FROM products WHERE id = '3dbfcc3e-3ec0-405b-8f1a-c536abf0533f';
UPDATE products SET name = 'Emperor Rum Royal Spiced'
WHERE id = 'bf5729b0-1b56-450d-8a8d-ca5eee0f0fbc';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 4 keepere — forventede links: Pape Clément 4, Heritage 2, Sherry Finish 2, Royal Spiced 2
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN (
--   '991d7c73-3a54-4002-b080-027285226e48','b722fcf7-96da-46a4-90dc-b274ecb4de97',
--   'ce89c15e-1387-4ddf-b74a-0d5bc4e08cca','bf5729b0-1b56-450d-8a8d-ca5eee0f0fbc');

-- K2: ingen retailer to gange på samme Emperor-produkt (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.name ILIKE '%emperor%'
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '3c3e28a9-be31-4815-bebf-57742a8bb89d','935c3828-c750-413f-a245-18e6a71e464e',
--   '6f3397b8-348b-4177-a99c-39051a52bbf9','4df8d99f-7763-45c6-819d-82c9eb7103c6',
--   'ee6af14a-a328-4d77-a95d-1efa046749d4','3dbfcc3e-3ec0-405b-8f1a-c536abf0533f');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.487 - 6 = 3.481 produkter, 4.512 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
