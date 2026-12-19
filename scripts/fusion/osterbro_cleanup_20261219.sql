-- Østerbro Vin: kassation af 4 ikke-produkt/kit-rækker efter re-scrape 2026-12-19
-- Fund: 46 links mod 42 i staging -> 4 stale. Alle fire er bevidst slettede:
--   1. Goslings Dark N Stormy Cocktailpakke m/6 Ginger beer  = KIT (flaske + tilbehør,
--      kit-vs-plain-præcedens fra runde 7b) OG udfaset af butikken
--   2. TIMs Exclusive Romkugler 6stk        = konfekt, ikke rom
--   3. En Aften i Rommens Tegn (arrangement) = billetsalg, ikke produkt
--   4. Gutss Cuban Spiced Rom Non-Alcoholic = alkoholfri (ISH-præcedensen)
-- INGEN 301-redirects: bevidst slettede ikke-produkter får korrekt 404
-- (patridom-precedens, 2026-12-14). Følg evt. GSC 404-rapport efter crawl.
-- Metode: slug-baserede CTE'er, produkt slettes KUN hvis linkløst bagefter.

BEGIN;

-- Kassationsliste (kun Østerbro-links, produkt-navne slås op via slug)
CREATE TABLE IF NOT EXISTS tmp_osterbro_kassation (slug TEXT, reason TEXT);
TRUNCATE tmp_osterbro_kassation;
INSERT INTO tmp_osterbro_kassation VALUES
  ('gosling-s-black-seal-dark-n-stormy-cocktailpakke-med-6-ginger-beer', 'kit: flaske + 6 ginger beer'),
  ('tims-exclusive-romkugler-verdens-bedste-romkugler-6stk',             'konfekt, ikke rom'),
  ('en-aften-i-rommens-tegn-smag-lyt-laer',                               'arrangement/billet'),
  ('gutss-cuban-spiced-rom-non-alcoholic',                                'alkoholfri');

-- 1) Priser på de ramte Østerbro-links
DELETE FROM prices
WHERE link_id IN (
  SELECT l.id
  FROM product_retailer_links l
  JOIN retailers r ON r.id = l.retailer_id
  JOIN products p ON p.id = l.product_id
  JOIN tmp_osterbro_kassation k ON k.slug = p.slug
  WHERE r.name = 'Østerbro Vin'
);

-- 2) Selve linkene
DELETE FROM product_retailer_links
WHERE id IN (
  SELECT l.id
  FROM product_retailer_links l
  JOIN retailers r ON r.id = l.retailer_id
  JOIN products p ON p.id = l.product_id
  JOIN tmp_osterbro_kassation k ON k.slug = p.slug
  WHERE r.name = 'Østerbro Vin'
);

-- 3) Produkterne, men KUN hvis de nu er helt linkløse
DELETE FROM products
WHERE slug IN (SELECT slug FROM tmp_osterbro_kassation)
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = products.id);

COMMIT;

-- Kontrol 1: Østerbro skal nu have PRÆCIS 42 links
SELECT COUNT(*) AS links, COUNT(DISTINCT l.product_id) AS produkter
FROM product_retailer_links l
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = 'Østerbro Vin';

-- Kontrol 2: 0 stale Østerbro-links (alle staging-URLer dækket og omvendt)
SELECT COUNT(*) AS stale
FROM product_retailer_links l
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = 'Østerbro Vin'
  AND l.product_url NOT IN (SELECT url FROM stg_osterbrovin_dk);

-- Kontrol 3: kassationstjek — produkterne skal være væk
SELECT COUNT(*) AS tilbage
FROM products
WHERE slug IN (SELECT slug FROM tmp_osterbro_kassation);

DROP TABLE IF EXISTS tmp_osterbro_kassation;
