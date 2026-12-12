-- Supervin-oprydning + orphan-rydning (2026-12-12)
--
-- Baggrund: Supervin-filen blev importeret i BEGGE versioner (v1 med
-- firma-præfikser i navnene + ISH alkoholfri; v2 med rene navne).
-- v1 vandt links+priser via URL-match; v2's produkter endte som 60
-- linkløse orphans. Desuden: Elijah Craig Bourbon Whisky (krydssalg!)
-- og ISH Rumish alkoholfri var LIVE med priser.
--
-- Trin 1: fjern de to krydssalg (prices -> links -> produkter).
-- Trin 2: ryd ALLE linkløse produkter (92: Supervin-dubletter,
--         Barlife-FL-rester fra 12-06, Juuls-Hampden fra
--         kalender-rydningen).
-- Trin 3: strip firma-præfikser fra Supervins live navne.
--
-- LEÆRDOM (Etape 2's vigtigste): når en scraper rettes efter sanity og
-- køres igen, overkirker write_import_sql den gamle SQL-fil — men hvis
-- den GAMMELE version allerede er pastet ind i en Supabase-tab, bliver
-- den kørt ved en fejl. Fremover: navngiv/slet gamle filversioner
-- eksplicit før genkørsel, og luk ALTID tabs efter hver importrunde.

BEGIN;

-- 1: Fjern de to live krydssalg hos Supervin (bourbon + alkoholfri):
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  JOIN products p ON p.id = l.product_id
  JOIN retailers r ON r.id = l.retailer_id
  WHERE r.name = 'Supervin'
    AND (p.name ILIKE '%Elijah Craig%' OR p.name ILIKE '%Rumish%'));

DELETE FROM product_retailer_links l
WHERE l.retailer_id = (SELECT id FROM retailers WHERE name = 'Supervin')
  AND l.product_id IN (
    SELECT p.id FROM products p
    WHERE p.name ILIKE '%Elijah Craig%' OR p.name ILIKE '%Rumish%');

DELETE FROM products p
WHERE (p.name ILIKE '%Elijah Craig%' OR p.name ILIKE '%Rumish%')
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- 2: Ryd ALLE linkløse produkter:
DELETE FROM products p
WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- 3: Strip firma-præfikser fra Supervins live produktnavne:
UPDATE products p
SET name = (regexp_replace(p.name,
  '^(1423 APS|Interbrands Denmark ApS|Edrington Denmark|A\.H\. Riise Spirits|'
  'Good One Global International LLC|La Tondena Distilleria|'
  'Ron Cueva 1501 Aps|Alta Gamma|Oliver & Oliver)\s+', ''))
WHERE EXISTS (
  SELECT 1 FROM product_retailer_links l
  JOIN retailers r ON r.id = l.retailer_id
  WHERE l.product_id = p.id AND r.name = 'Supervin');

-- Kontrol 1: Supervins prisantal (forvent 129):
SELECT r.name, COUNT(*) AS priser FROM prices p
JOIN product_retailer_links l ON l.id = p.link_id
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = 'Supervin' AND p.scraped_at >= '2026-12-12'
GROUP BY r.name;

-- Kontrol 2: linkløse produkter (forvent 0):
SELECT COUNT(*) AS orphans FROM products p
WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol 3: resterende præfiks-navne hos Supervin (forvent 0 rækker):
SELECT p.name FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name = 'Supervin'
  AND p.name ~ '^(1423|Interbrands|Edrington|Good One|La Tondena|Alta Gamma|Oliver & Oliver)';

COMMIT;
