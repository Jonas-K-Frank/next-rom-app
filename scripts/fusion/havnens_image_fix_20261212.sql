-- ============================================================
-- HAVNENS VIN BILLED-FIKS (2026-12-12)
--
-- KILDE: Frisk re-scrape med rettede havnens.py (h1-blok-regex +
-- og:image med \s+ og begge attr-ordener). 17 af de 18 manglende
-- produkter fik billeder; den 18. (A.H. Riise 1888 Copenhagen
-- Gold Medal Sample Pack) findes ikke længere i butikkens
-- katalog og falder naturligt ud (ingen frisk pris).
--
-- NB: Der køres IKKE fuld re-import (navnene i DB er kurateret;
-- en re-import ville skabe dubletter). Kun billed-UPDATEs.
-- Matchning på produkt-id, ikke navn.
-- ============================================================

BEGIN;

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/a/_/a.h._riise_black_barrel_navy_spiced.jpeg'
WHERE id = 'b068b242-9157-4092-ae08-96082495955c';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/a/_/a.h._riise_signature_master_blender_collection.png'
WHERE id = '4ff9f140-a256-4c58-95ae-ad3863827d36';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/a/u/autentico-nativo-rum-aged-15-years.jpg'
WHERE id = '1982395f-485a-4f55-8209-bedc70ca3326';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/a/u/aut_ntico-nativo-rum-xo-finished-in-cognac-barrels-web.jpg'
WHERE id = 'bc052203-face-491c-864c-87a606bb88a4';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/b/c/bc14.jpg'
WHERE id = '9b776577-845d-4e43-baef-98f880435b27';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/e/s/espero_caribbean_coconut_rum_giftbox.jpg'
WHERE id = '439d928a-f46e-4c9b-a551-f34c5040f60d';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/c/a/caiman.png'
WHERE id = 'adc70cd5-e1bc-482d-afcb-8b159c0a8bc9';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/n/a/navy-island-jamaica-limited-edition.png'
WHERE id = '3f18c87b-24e8-43cb-8ea0-1084eb32272b';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/5/0/50646422.jpg'
WHERE id = '850cc0b0-cd36-445a-a626-df24e81f4bad';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/q/u/quorhum_16_terra_nova-photoroom_1_.png'
WHERE id = '62adb835-42a5-436c-954e-0b88bc586bda';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/r/o/ron_santiago_20_anos-photoroom.png'
WHERE id = '3446f57f-a48f-441d-8194-8f3fdac638d4';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/s/t/strpj_80_original_1l.png'
WHERE id = 'ea68fccf-6e5b-4557-8d51-ed50f60b1231';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/s/t/stroh-jagertee-40-vol-1l.jpg'
WHERE id = 'f72d935e-d873-40a1-83c0-52fa0c3e66a5';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/t/a/takamaka_rum_blanc.png'
WHERE id = '8a30ba29-54c3-4773-94c0-61f56ff302a1';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/1/8/180522-product-image-e1a50c96-76c6-4006-ba0c-ee95f6dca0e7.png'
WHERE id = '21df5769-a10a-431c-8c05-9290d39cf0d6';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/v/e/vesper-reserve-sundown-40-abv-70-cl.png'
WHERE id = 'b39a4fe1-2045-4628-b01f-67d9fe7187e8';

UPDATE products SET image_url = 'https://havnens-vin.dk/media/catalog/product/cache/19b4615574689008d53b3d7be7104d83/w/o/worthy-park-special-casks-series-cognac-11-ans-55-copie.jpg'
WHERE id = 'ff4ddece-006b-461a-bb62-31f149fbf912';

-- Kontrol
SELECT
  (SELECT count(*) FROM products WHERE image_url IS NULL) AS uden_billede_skal_vaere_1,
  (SELECT count(*) FROM products WHERE image_url LIKE '%havnens-vin.dk%') AS havnens_billeder;

COMMIT;
