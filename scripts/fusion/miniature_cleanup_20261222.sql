-- MINIATUR-OPRYDNING (2026-12-22): 9 volumen-fikses + 3 smagekasse-sletninger.
-- Fundet via systematisk tjek: miniaturer med '5 cl' i navnet men volume_ml = 700
-- (parseren har sat hovedflaskens volumen på miniaturen — 4. gang samme bug-mønster,
-- nu bekræftet systematisk: se journal-note 2026-12-21/22).
-- Sættene slettes efter JONAS-REGLEN (2026-12-21): smagekasser/kalendere = UD.
-- Bevidst slettede produkter får INTET redirect (korrekt 404).

BEGIN;

-- 1) Vagt: de 3 smagekasser skal findes
DO $$
DECLARE s1 int; s2 int; s3 int;
BEGIN
  SELECT count(*) INTO s1 FROM products WHERE slug = 'rum-nation-miniature-gavesaet-single-domaine-rom-40';
  SELECT count(*) INTO s2 FROM products WHERE slug = 'the-rum-box-world-class-spirits-yellow-edition-miniature-gavesaet-spirit-drink';
  SELECT count(*) INTO s3 FROM products WHERE slug = 'ultimatum-rum-miniature-set';
  IF s1 <> 1 OR s2 <> 1 OR s3 <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: s1=% s2=% s3=%', s1, s2, s3;
  END IF;
END $$;

-- 2) Kaskade-sletning af de 3 smagekasser (prices → links → products)
DELETE FROM prices WHERE link_id IN (
    SELECT id FROM product_retailer_links WHERE product_id IN (
        SELECT id FROM products WHERE slug IN (
            'rum-nation-miniature-gavesaet-single-domaine-rom-40',
            'the-rum-box-world-class-spirits-yellow-edition-miniature-gavesaet-spirit-drink',
            'ultimatum-rum-miniature-set'
        )
    )
);
DELETE FROM product_retailer_links WHERE product_id IN (
    SELECT id FROM products WHERE slug IN (
        'rum-nation-miniature-gavesaet-single-domaine-rom-40',
        'the-rum-box-world-class-spirits-yellow-edition-miniature-gavesaet-spirit-drink',
        'ultimatum-rum-miniature-set'
    )
);
DELETE FROM products WHERE slug IN (
    'rum-nation-miniature-gavesaet-single-domaine-rom-40',
    'the-rum-box-world-class-spirits-yellow-edition-miniature-gavesaet-spirit-drink',
    'ultimatum-rum-miniature-set'
);

-- 3) Volumen-fikses: 9 enkelt-miniaturer 700 → 50 (navne-vagt på hver)
UPDATE products SET volume_ml = 50
WHERE slug = 'abuelo-miniature-anejo-reserva-especial-panama-rom'
  AND name ILIKE '%miniature%anejo%reserva%especial%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'bacardi-miniature-carta-blanca-puerto-rico-rom'
  AND name ILIKE '%miniature%carta blanca%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'companero-miniature-elixir-orange-trinidad-romlikor'
  AND name ILIKE '%miniature%elixir orange%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'companero-miniature-extra-anejo-ron-panama-spirit-drink-rom'
  AND name ILIKE '%miniature%extra anejo%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'pussers-miniature-gunpowder-proof-british-navy-rom'
  AND name ILIKE '%miniature%gunpowder%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'rum-nation-miniature-demerara-release-solera-no-14-limited-edition-rom'
  AND name ILIKE '%miniature%demerara%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'rum-nation-miniature-guatemala-gran-reserva-limited-edition-rom'
  AND name ILIKE '%miniature%guatemala%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'rum-nation-miniature-panama-10-ar-solera-limited-edition-rom'
  AND name ILIKE '%miniature%panama%5 cl%' AND volume_ml = 700;

UPDATE products SET volume_ml = 50
WHERE slug = 'rum-nation-miniature-peruano-8-ar-limited-edition-peru-rom'
  AND name ILIKE '%miniature%peruano%5 cl%' AND volume_ml = 700;

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: ingen '5 cl'-miniaturer med forkert volumen tilbage (skal give 0)
-- SELECT count(*) FROM products
-- WHERE name ILIKE '%miniature%' AND name ~* '5\s?cl' AND volume_ml <> 50;

-- K2: smagekasserne væk (skal give 0)
-- SELECT count(*) FROM products WHERE slug IN (
--   'rum-nation-miniature-gavesaet-single-domaine-rom-40',
--   'the-rum-box-world-class-spirits-yellow-edition-miniature-gavesaet-spirit-drink',
--   'ultimatum-rum-miniature-set');

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: totaler (forvent: 3.518 - 3 = 3.515 produkter; links faldt med sættenes links)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
