-- FUSION: Abuelo Añejo Reserva Superior 7 años (Panama, 70 cl, 40 %) — 2026-12-21
-- Fundet via Jonas (duo på forsiden), fuld klynge viste FEM rækker af samme flaske.
-- Keeper: e8a83b9e (6 links, vol 700, abv 40, korrekt Panama-beskrivelse)
-- Tabere: 073db99d (Whiskyeksperten), 8ed8d2e4 (Supervin "Mac Y Ron"),
--         16b2e326 (LG+Silkevin — INDEHOLTER "cubanske rom"-FEJL i beskrivelse,
--         som dør med rækken), 501a4a6b (Barlife)
-- Ingen butiksoverlap. BONUS-FIKS: Abuelo Miniature 7 år 5 cl (a1aad680)
-- volume 700 → 50 (samme parser-fejl som 12-års-miniaturen).

BEGIN;

-- 1) Vagt: keeper + 4 tabere skal findes ufuseret
DO $$
DECLARE
  k int; t1 int; t2 int; t3 int; t4 int;
BEGIN
  SELECT count(*) INTO k FROM products WHERE id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8';
  SELECT count(*) INTO t1 FROM products WHERE id = '073db99d-4406-461a-bf92-f763119cf360';
  SELECT count(*) INTO t2 FROM products WHERE id = '8ed8d2e4-33d3-4539-bf98-1a73661b99b9';
  SELECT count(*) INTO t3 FROM products WHERE id = '16b2e326-97c0-48f3-9922-bbddfc22274e';
  SELECT count(*) INTO t4 FROM products WHERE id = '501a4a6b-9f46-4d0c-a267-7ae584afb8a9';
  IF k <> 1 OR t1 <> 1 OR t2 <> 1 OR t3 <> 1 OR t4 <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: k=% t1=% t2=% t3=% t4=%', k, t1, t2, t3, t4;
  END IF;
END $$;

-- 2) Flyt tabernes links (med pris-historik) til keeperen — én ad gangen
UPDATE product_retailer_links SET product_id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8'
WHERE product_id = '073db99d-4406-461a-bf92-f763119cf360';
UPDATE product_retailer_links SET product_id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8'
WHERE product_id = '8ed8d2e4-33d3-4539-bf98-1a73661b99b9';
UPDATE product_retailer_links SET product_id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8'
WHERE product_id = '16b2e326-97c0-48f3-9922-bbddfc22274e';
UPDATE product_retailer_links SET product_id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8'
WHERE product_id = '501a4a6b-9f46-4d0c-a267-7ae584afb8a9';

-- 3) Slet taber-produkterne (nu uden links)
DELETE FROM products WHERE id IN (
  '073db99d-4406-461a-bf92-f763119cf360',
  '8ed8d2e4-33d3-4539-bf98-1a73661b99b9',
  '16b2e326-97c0-48f3-9922-bbddfc22274e',
  '501a4a6b-9f46-4d0c-a267-7ae584afb8a9'
);

-- 4) Kurater keeper-navnet (butiks-jargon "Rom Fra Panama" ud; officielt navn ind)
UPDATE products
SET name = 'Abuelo Añejo Reserva Superior 7 År'
WHERE id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8';

-- 5) BONUS-FIKS: Abuelo Miniature 7 år 5 cl volume 700 → 50
UPDATE products SET volume_ml = 50
WHERE id = 'a1aad680-a3d2-499f-8241-44b8626ee236' AND volume_ml = 700;

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: keeper = 1 produkt, 10 links, 700 ml, 40 %, kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = 'e8a83b9e-25a2-421a-ae72-72f910afb1e8';

-- K2: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '073db99d-4406-461a-bf92-f763119cf360',
--   '8ed8d2e4-33d3-4539-bf98-1a73661b99b9',
--   '16b2e326-97c0-48f3-9922-bbddfc22274e',
--   '501a4a6b-9f46-4d0c-a267-7ae584afb8a9');

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: miniature rettet (skal give volume_ml = 50)
-- SELECT name, volume_ml FROM products WHERE id = 'a1aad680-a3d2-499f-8241-44b8626ee236';

-- K5: totaler (forvent: 3.522 - 4 = 3.518 produkter, 4.519 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;

-- K6: ingen "cubanske rom"/"cubansk rom" tilbage i Abuelo-beskrivelser (skal give 0)
-- SELECT count(*) FROM products WHERE name ILIKE '%abuelo%' AND description ~* 'cubansk';
