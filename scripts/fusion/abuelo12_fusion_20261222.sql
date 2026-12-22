-- FUSION: Abuelo Añejo 12 años (Panama, 70 cl, 40 %) — 2026-12-22
-- Den store Abuelo 12-klynge: 7 fragmenter → 1.
-- Verificeret: Supervins "Mac Y Ron Abuelo 12 Års" = Ron Abuelo 12 Års (PDP:
-- Panama, 40 %, 70 cl; "Mac Y" er butikkens producent-kategori, ikke produkt).
-- Keeper: 376937c3 (3 links, vol 700, abv 40) — slug: ron-abuelo-12-ar-gran-reserva-rum
-- Tabere: 242042b5 (Spitus), 73d71652 (Silkevin, har i går rettet Panama-beskrivelse),
--          2c62f31c (Vinhuset/Rombo/Barlife, vol NULL), e19fdcc (Whiskyeksperten),
--          05e6c2d3 (Juuls), 9343006b (Supervin "Mac Y Ron")
-- Ingen butiksoverlap: keeper Vinkyperen/Uhrskov/Whisky.dk.

BEGIN;

-- 1) Vagt: keeper + 6 tabere ufuseret
DO $$
DECLARE k int; t1 int; t2 int; t3 int; t4 int; t5 int; t6 int;
BEGIN
  SELECT count(*) INTO k  FROM products WHERE id = '376937c3-60e1-4f7f-8b07-346fdece647d';
  SELECT count(*) INTO t1 FROM products WHERE id = '242042b5-317c-4520-acd2-75405b4ead30';
  SELECT count(*) INTO t2 FROM products WHERE id = '73d71652-1a31-487c-b7ce-08d86939548f';
  SELECT count(*) INTO t3 FROM products WHERE id = '2c62f31c-59a4-46ad-b0a0-dfd122c202e7';
  SELECT count(*) INTO t4 FROM products WHERE id = 'e19ffdcc-33af-427a-900b-d56ab6fb89e5';
  SELECT count(*) INTO t5 FROM products WHERE id = '05e6c2d3-9c9f-4cd4-9ced-cdf6d058cde9';
  SELECT count(*) INTO t6 FROM products WHERE id = '9343006b-afa8-44e8-b254-3400852ffcf0';
  IF k <> 1 OR t1 <> 1 OR t2 <> 1 OR t3 <> 1 OR t4 <> 1 OR t5 <> 1 OR t6 <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: k=% t1=% t2=% t3=% t4=% t5=% t6=%', k, t1, t2, t3, t4, t5, t6;
  END IF;
END $$;

-- 2) Flyt tabernes links (med pris-historik) til keeperen — én ad gangen
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = '242042b5-317c-4520-acd2-75405b4ead30';
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = '73d71652-1a31-487c-b7ce-08d86939548f';
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = '2c62f31c-59a4-46ad-b0a0-dfd122c202e7';
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = 'e19ffdcc-33af-427a-900b-d56ab6fb89e5';
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = '05e6c2d3-9c9f-4cd4-9ced-cdf6d058cde9';
UPDATE product_retailer_links SET product_id = '376937c3-60e1-4f7f-8b07-346fdece647d'
WHERE product_id = '9343006b-afa8-44e8-b254-3400852ffcf0';

-- 3) Slet taber-produkterne (nu uden links)
DELETE FROM products WHERE id IN (
  '242042b5-317c-4520-acd2-75405b4ead30',
  '73d71652-1a31-487c-b7ce-08d86939548f',
  '2c62f31c-59a4-46ad-b0a0-dfd122c202e7',
  'e19ffdcc-33af-427a-900b-d56ab6fb89e5',
  '05e6c2d3-9c9f-4cd4-9ced-cdf6d058cde9',
  '9343006b-afa8-44e8-b254-3400852ffcf0'
);

-- 4) Kurater keeper-navnet (butiks-jargon "Gran Reserva Rum, 40%" ud)
UPDATE products
SET name = 'Ron Abuelo Añejo 12 År'
WHERE id = '376937c3-60e1-4f7f-8b07-346fdece647d';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: keeper = 1 produkt, 9 links (3 + 6), 700 ml, 40 %, kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '376937c3-60e1-4f7f-8b07-346fdece647d';

-- K2: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '242042b5-317c-4520-acd2-75405b4ead30',
--   '73d71652-1a31-487c-b7ce-08d86939548f',
--   '2c62f31c-59a4-46ad-b0a0-dfd122c202e7',
--   'e19ffdcc-33af-427a-900b-d56ab6fb89e5',
--   '05e6c2d3-9c9f-4cd4-9ced-cdf6d058cde9',
--   '9343006b-afa8-44e8-b254-3400852ffcf0');

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: keeper-beskrivelsen (tjek at Panama-beskrivelsen overlevede — hvis NULL, tag Silkevin-teksten fra i går)
-- SELECT description IS NOT NULL AS has_desc, description FROM products
-- WHERE id = '376937c3-60e1-4f7f-8b07-346fdece647d';

-- K5: totaler (forvent: 3.515 - 6 = 3.509 produkter, 4.516 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;

-- K6: ingen 'cubansk' i Abuelo-beskrivelser (skal give 0)
-- SELECT count(*) FROM products WHERE name ILIKE '%abuelo%' AND description ~* 'cubansk';
