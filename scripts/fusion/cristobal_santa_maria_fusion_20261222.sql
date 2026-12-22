-- FUSION: Ron Cristobal Santa Maria-familien (Dominikansk Republik, 70 cl) — 2026-12-22
-- 14 rækker → 6 produkter. Ingen butiksoverlap i nogen klynge → alle links flyttes.
-- IKKE RØRT (forskellige/utjekkede udgaver): PX Sherry Finish 43% (Whisky.dk),
-- PX-Sherry Cask 2009 42% (Kokkens — abv-konflikt 42 vs 43, udgave-uklar),
-- Ruby Port Finish (standalone). Tjek PX-spørgsmålet ved næste runde.

BEGIN;

-- 1) Vagt: alle 14 fusions-rækker ufuseret
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '83833d65-132b-41bf-9fa0-256d08110d7e','deb96019-8cba-4975-b2d7-9d31e2493e16',
    '47ba630d-4dbd-4d22-94ee-10ad48da81b1',
    '67188b47-0fd7-4efb-8fc2-ba376b64cedf','9a16f8c8-a856-45d5-8494-249fe4edd404',
    '4b6629bc-6d99-4d0c-97e6-835ee120ad5d','67fd73c4-a187-446b-8761-397062fb431b',
    '5572c589-2186-497d-8f20-11975e62555c','a8744fb1-3d8c-436f-ad7f-1e4800a2a2b8',
    '0c40eccf-241e-4af7-8778-890698a101ba',
    '0a779411-a571-454b-8939-1978bffceec8','170500b2-111d-4c9f-845d-8ac6cd5e8a8d',
    'cbb1d1e9-b2c9-4d8e-9ba8-232439bfe5b1','182941a4-d5ad-415f-bfbb-b5659c7d3afd');
  IF c <> 14 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 14 rækker', c;
  END IF;
END $$;

-- 2) CALVADOS: keeper 83833d65 (HJ Hansen, 700/42) ← Kokkens (vol null) + Whisky.dk
UPDATE product_retailer_links SET product_id = '83833d65-132b-41bf-9fa0-256d08110d7e'
WHERE product_id IN ('deb96019-8cba-4975-b2d7-9d31e2493e16',
                     '47ba630d-4dbd-4d22-94ee-10ad48da81b1');
DELETE FROM products WHERE id IN ('deb96019-8cba-4975-b2d7-9d31e2493e16',
                                  '47ba630d-4dbd-4d22-94ee-10ad48da81b1');
UPDATE products SET name = 'Ron Cristobal Santa Maria Calvados Cask Finish'
WHERE id = '83833d65-132b-41bf-9fa0-256d08110d7e';

-- 3) RED WINE: keeper 67188b47 (HJ Hansen, 700/42) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '67188b47-0fd7-4efb-8fc2-ba376b64cedf'
WHERE product_id = '9a16f8c8-a856-45d5-8494-249fe4edd404';
DELETE FROM products WHERE id = '9a16f8c8-a856-45d5-8494-249fe4edd404';
UPDATE products SET name = 'Ron Cristobal Santa Maria Red Wine Cask Finish'
WHERE id = '67188b47-0fd7-4efb-8fc2-ba376b64cedf';

-- 4) MOSCATEL: keeper 4b6629bc (HJ Hansen, 700/43) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '4b6629bc-6d99-4d0c-97e6-835ee120ad5d'
WHERE product_id = '67fd73c4-a187-446b-8761-397062fb431b';
DELETE FROM products WHERE id = '67fd73c4-a187-446b-8761-397062fb431b';
UPDATE products SET name = 'Ron Cristobal Santa Maria Moscatel Cask Finish'
WHERE id = '4b6629bc-6d99-4d0c-97e6-835ee120ad5d';

-- 5) PINEAU: keeper 5572c589 (HJ Hansen, 700/43) ← Dahls (abv 40-afvigelse) + Whisky.dk
UPDATE product_retailer_links SET product_id = '5572c589-2186-497d-8f20-11975e62555c'
WHERE product_id IN ('a8744fb1-3d8c-436f-ad7f-1e4800a2a2b8',
                     '0c40eccf-241e-4af7-8778-890698a101ba');
DELETE FROM products WHERE id IN ('a8744fb1-3d8c-436f-ad7f-1e4800a2a2b8',
                                  '0c40eccf-241e-4af7-8778-890698a101ba');
UPDATE products SET name = 'Ron Cristobal Santa Maria Pineau Cask Finish'
WHERE id = '5572c589-2186-497d-8f20-11975e62555c';

-- 6) VINTAGE 2009: keeper 0a779411 (Dahls + HJ Hansen, 2 links, 700/45) ← Whisky.dk
UPDATE product_retailer_links SET product_id = '0a779411-a571-454b-8939-1978bffceec8'
WHERE product_id = '170500b2-111d-4c9f-845d-8ac6cd5e8a8d';
DELETE FROM products WHERE id = '170500b2-111d-4c9f-845d-8ac6cd5e8a8d';
UPDATE products SET name = 'Ron Cristobal Santa Maria Vintage 2009'
WHERE id = '0a779411-a571-454b-8939-1978bffceec8';

-- 7) SHERRY CASK FINISH 2025: keeper cbb1d1e9 (HJ Hansen + Uhrskov, 2 links, 700/42) ← Whisky.dk
UPDATE product_retailer_links SET product_id = 'cbb1d1e9-b2c9-4d8e-9ba8-232439bfe5b1'
WHERE product_id = '182941a4-d5ad-415f-bfbb-b5659c7d3afd';
DELETE FROM products WHERE id = '182941a4-d5ad-415f-bfbb-b5659c7d3afd';
UPDATE products SET name = 'Ron Cristobal Santa Maria Sherry Cask Finish 2025'
WHERE id = 'cbb1d1e9-b2c9-4d8e-9ba8-232439bfe5b1';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de 6 keepere — forventede links: Calvados 3, Red Wine 2, Moscatel 2, Pineau 3, Vintage 3, Sherry 2025: 3
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN (
--   '83833d65-132b-41bf-9fa0-256d08110d7e','67188b47-0fd7-4efb-8fc2-ba376b64cedf',
--   '4b6629bc-6d99-4d0c-97e6-835ee120ad5d','5572c589-2186-497d-8f20-11975e62555c',
--   '0a779411-a571-454b-8939-1978bffceec8','cbb1d1e9-b2c9-4d8e-9ba8-232439bfe5b1');

-- K2: ingen retailer to gange på samme Cristobal-produkt (skal give 0)
-- SELECT p.id, r.name, count(*) FROM product_retailer_links l
-- JOIN products p ON p.id = l.product_id JOIN retailers r ON r.id = l.retailer_id
-- WHERE p.name ILIKE '%cristobal%'
-- GROUP BY p.id, r.name HAVING count(*) > 1;

-- K3: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   'deb96019-8cba-4975-b2d7-9d31e2493e16','47ba630d-4dbd-4d22-94ee-10ad48da81b1',
--   '9a16f8c8-a856-45d5-8494-249fe4edd404','67fd73c4-a187-446b-8761-397062fb431b',
--   'a8744fb1-3d8c-436f-ad7f-1e4800a2a2b8','0c40eccf-241e-4af7-8778-890698a101ba',
--   '170500b2-111d-4c9f-845d-8ac6cd5e8a8d','182941a4-d5ad-415f-bfbb-b5659c7d3afd');

-- K4: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K5: totaler (forvent: 3.495 - 8 = 3.487 produkter, 4.512 links uændret — alle flyt, ingen dubletter)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
