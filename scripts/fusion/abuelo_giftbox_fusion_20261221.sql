-- FUSION: Abuelo-gaveæske (12 år 70 cl + Two Oaks 20 cl smagsprøve) — 2026-12-21
-- Fundet via Jonas-screenshot (Uhrskov 449 kr. vs. Silkevin 425 kr. som to kort).
-- JONAS-AFGØRELSE 2026-12-21: gaveæske med ÉN fuld flaske + tilkøbs-smagsprøve
-- ER tilladt (multi-flaske-reglen gælder kalendere/rene multi-pakker).
-- Keeper: 9b4404f9 Rombo (identificerede korrekt æsken som 700 + 200; volume_ml sættes til HOVEDFLASKEN 700, jonas-konvention)
-- Tabere: 271f35b9 Uhrskov (vol 200), 61d68d9d Silkevin (200), 61e65427 Spitus (200)
-- Ingen butiksoverlap (Rombo/Uhrskov/Silkevin/Spitus) → ingen konflikt-links.
-- BONUS-FIKS: Abuelo Miniature 5 cl (6885a3ca) har volume 700 → rettes til 50.

BEGIN;

-- 1) Vagt: keeper + 3 tabere skal alle findes ufuseret
DO $$
DECLARE
  k int; t1 int; t2 int; t3 int;
BEGIN
  SELECT count(*) INTO k FROM products WHERE id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a';
  SELECT count(*) INTO t1 FROM products WHERE id = '271f35b9-8534-4db6-bf3d-27146a65e505';
  SELECT count(*) INTO t2 FROM products WHERE id = '61d68d9d-377a-42a6-9e73-8aa6cfe34edc';
  SELECT count(*) INTO t3 FROM products WHERE id = '61e65427-3cd4-45d5-975a-854d243707a7';
  IF k <> 1 OR t1 <> 1 OR t2 <> 1 OR t3 <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: k=% t1=% t2=% t3=%', k, t1, t2, t3;
  END IF;
END $$;

-- 2) Flyt tabernes links (med pris-historik) til keeperen — én ad gangen
UPDATE product_retailer_links SET product_id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a'
WHERE product_id = '271f35b9-8534-4db6-bf3d-27146a65e505';
UPDATE product_retailer_links SET product_id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a'
WHERE product_id = '61d68d9d-377a-42a6-9e73-8aa6cfe34edc';
UPDATE product_retailer_links SET product_id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a'
WHERE product_id = '61e65427-3cd4-45d5-975a-854d243707a7';

-- 3) Slet taber-produkterne (nu uden links)
DELETE FROM products WHERE id IN (
  '271f35b9-8534-4db6-bf3d-27146a65e505',
  '61d68d9d-377a-42a6-9e73-8aa6cfe34edc',
  '61e65427-3cd4-45d5-975a-854d243707a7'
);

-- 4) Kurater keeper-navnet ("sample" er butiks-jargon; æsken er mere præcist)
--    VOLUME-KONVENTION (Jonas 2026-12-21): gaveæske m/1 flaske + 1 smagsprøve
--    → volume_ml = HOVEDFLASKEN (700), glas-konventionen; splittet (70+20) står i navnet.
UPDATE products
SET name = 'Abuelo 12 år + Abuelo Two Oaks gaveæske (70 cl + 20 cl)',
    volume_ml = 700
WHERE id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a';

-- 5) BONUS-FIKS: Abuelo Miniature 5 cl havde volume 700 (parser-fejl) → 50
UPDATE products SET volume_ml = 50
WHERE id = '6885a3ca-a73d-4ad9-9bf3-575064b343cb' AND volume_ml = 700;

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: keeper = 1 produkt, 4 forhandlere, 700 ml (hovedflaske-konvention), kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '9b4404f9-9d9b-42ec-9c54-c4c4b7652f9a';

-- K2: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '271f35b9-8534-4db6-bf3d-27146a65e505',
--   '61d68d9d-377a-42a6-9e73-8aa6cfe34edc',
--   '61e65427-3cd4-45d5-975a-854d243707a7');

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: miniature rettet (skal give volume_ml = 50)
-- SELECT name, volume_ml FROM products WHERE id = '6885a3ca-a73d-4ad9-9bf3-575064b343cb';

-- K5: totaler (forvent: 3.522 produkter efter 3 sletninger)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
