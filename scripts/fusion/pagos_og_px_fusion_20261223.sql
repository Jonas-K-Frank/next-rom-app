-- FUSION: Hampden Pagos-slutstry + Cristobal PX Sherry (2026-12-23)
-- Jonas-verificeringer: (1) de tre sidste PAGOS-rækker (generisk, 2023, "Batch 3 2024")
-- er ENS med Pagos Batch 4-keeperen 790506d9 → fuseres ind; Uhrskov/Juuls-taber-links
-- smides (butiks-dedup — keeperen har allerede begge butikker). (2) Kokkens "2009
-- PX-Sherry Cask" og Whisky.dks "PX Sherry Finish 43%" = samme flaske (dest. 2009,
-- PX-sherryfade, 2395 flasker) → fuseres.

BEGIN;

-- 1) Vagt: alle 4 rækker ufuseret, keeper findes
DO $$
DECLARE c int; k int;
BEGIN
  SELECT count(*) INTO k FROM products WHERE id = '790506d9-1953-459f-ace7-54d2c4941ec9';
  SELECT count(*) INTO c FROM products WHERE id IN (
    '9685f213-b689-443a-b06f-582d080c6d92',
    '8806facc-e7eb-446e-a49d-4f67bc1d1cbb',
    'a5824b9d-63cf-44b2-9046-cf64179210c7',
    '3891f783-2d1d-4ab6-98a1-453f5ee71935',
    '5725c4a2-6ed0-404e-8082-c29ecc8a4e13');
  IF k <> 1 OR c <> 5 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: keeper=% rækker=%', k, c;
  END IF;
END $$;

-- 2) HAMPDEN PAGOS: taber 9685f213 (Uhrskov + Whisky.dk) → Whisky.dk-link FLYTTES,
--    Uhrskov-generisk-link SMIDES (keeper har allerede Uhrskovs batch-4-URL)
UPDATE product_retailer_links SET product_id = '790506d9-1953-459f-ace7-54d2c4941ec9'
WHERE product_id = '9685f213-b689-443a-b06f-582d080c6d92'
  AND retailer_id NOT IN (SELECT retailer_id FROM product_retailer_links
                          WHERE product_id = '790506d9-1953-459f-ace7-54d2c4941ec9');
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id = '9685f213-b689-443a-b06f-582d080c6d92');
DELETE FROM product_retailer_links WHERE product_id = '9685f213-b689-443a-b06f-582d080c6d92';
DELETE FROM products WHERE id = '9685f213-b689-443a-b06f-582d080c6d92';

-- 3) HAMPDEN PAGOS 2023 (Vinkyperen): link FLYTTES (ny butik)
UPDATE product_retailer_links SET product_id = '790506d9-1953-459f-ace7-54d2c4941ec9'
WHERE product_id = '8806facc-e7eb-446e-a49d-4f67bc1d1cbb';
DELETE FROM products WHERE id = '8806facc-e7eb-446e-a49d-4f67bc1d1cbb';

-- 4) HAMPDEN "BATCH 3 2024" (Juuls): taber-link SMIDES (keeper har allerede Juuls)
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id = 'a5824b9d-63cf-44b2-9046-cf64179210c7');
DELETE FROM product_retailer_links WHERE product_id = 'a5824b9d-63cf-44b2-9046-cf64179210c7';
DELETE FROM products WHERE id = 'a5824b9d-63cf-44b2-9046-cf64179210c7';

-- 5) CRISTOBAL PX SHERRY FINISH: keeper 5725c4a2 (Whisky.dk, 700/43) ← Kokkens (vol/abv null)
UPDATE product_retailer_links SET product_id = '5725c4a2-6ed0-404e-8082-c29ecc8a4e13'
WHERE product_id = '3891f783-2d1d-4ab6-98a1-453f5ee71935';
DELETE FROM products WHERE id = '3891f783-2d1d-4ab6-98a1-453f5ee71935';
UPDATE products SET name = 'Ron Cristobal Santa Maria PX Sherry Finish'
WHERE id = '5725c4a2-6ed0-404e-8082-c29ecc8a4e13';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: Pagos-keeperen — forvent 5 links: Juuls, Rombo, Uhrskov, Whisky.dk, Vinkyperen
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '790506d9-1953-459f-ace7-54d2c4941ec9';

-- K2: PX-keeperen — forvent 2 links (Whisky.dk + Kokkens), 700/43, kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '5725c4a2-6ed0-404e-8082-c29ecc8a4e13';

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '9685f213-b689-443a-b06f-582d080c6d92','8806facc-e7eb-446e-a49d-4f67bc1d1cbb',
--   'a5824b9d-63cf-44b2-9046-cf64179210c7','3891f783-2d1d-4ab6-98a1-453f5ee71935');

-- K4: ingen retailer to gange på Pagos-keeperen (skal give 0)
-- SELECT r.name, count(*) FROM product_retailer_links l
-- JOIN retailers r ON r.id = l.retailer_id
-- WHERE l.product_id = '790506d9-1953-459f-ace7-54d2c4941ec9'
-- GROUP BY r.name HAVING count(*) > 1;

-- K5: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K6: totaler (forvent: 3.463 - 4 = 3.459 produkter, 4.511 - 2 = 4.509 links)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
