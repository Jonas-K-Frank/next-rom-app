-- FUSION: Opthimus 25 — sidste boks (2026-12-23)
-- Jonas-etiket: Spitus-flasken = 38% ⇒ REGULÆR Opthimus 25 Años (navnet
-- "Summa Cum Laude" var butiks-fejl; SCL-udgaven er 45,1% hos Andrup/Havnens/Rombo).
-- Regular: keeper 1160a7f9 (Vinkyperen, 700/38, navn tættest på regular)
--          ← Spitus 4f1aa21e (SCL-navn dør med taberen).
-- SCL: db2c58dc allerede samlet (3 links, 45,1%) — KUN navne-kuratering.

BEGIN;

-- 1) Vagt: alle tre rækker i korrekt stand
DO $$
DECLARE c int;
BEGIN
  SELECT count(*) INTO c FROM products WHERE id IN (
    '1160a7f9-b338-4a3f-b8a6-f527619a25a7',  -- regular keeper (Vinkyperen)
    '4f1aa21e-a936-45ad-a8e3-cd7d60aa645a',  -- Spitus taber
    'db2c58dc-c396-40f6-91e2-2d6ffdb58aa1'); -- SCL (navne-UPDATE)
  IF c <> 3 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: fandt % af 3 rækker', c;
  END IF;
END $$;

-- 2) OPTHIMUS 25 ÅR SOLERA (regular, 38%): flyt Spitus-linket, slet taber
UPDATE product_retailer_links SET product_id = '1160a7f9-b338-4a3f-b8a6-f527619a25a7'
WHERE product_id = '4f1aa21e-a936-45ad-a8e3-cd7d60aa645a';
DELETE FROM products WHERE id = '4f1aa21e-a936-45ad-a8e3-cd7d60aa645a';
UPDATE products SET name = 'Opthimus 25 År Solera'
WHERE id = '1160a7f9-b338-4a3f-b8a6-f527619a25a7';

-- 3) OPTHIMUS 25 SUMMA CUM LAUDE (45,1%): navne-kuratering
UPDATE products SET name = 'Opthimus 25 Summa Cum Laude'
WHERE id = 'db2c58dc-c396-40f6-91e2-2d6ffdb58aa1';

COMMIT;

-- ===== KONTROLLER =====

-- K1: de to 25-produkter — forvent: Solera 2 links (Spitus + Vinkyperen, 38%),
--     SCL 3 links (Andrup + Havnens + Rombo, 45,1%), kuraterede navne
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT string_agg(r.name, ', ') FROM product_retailer_links l
--         JOIN retailers r ON r.id = l.retailer_id WHERE l.product_id = p.id) AS butikker,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE id IN ('1160a7f9-b338-4a3f-b8a6-f527619a25a7',
--                               'db2c58dc-c396-40f6-91e2-2d6ffdb58aa1');

-- K2: taber væk (skal give 0)
-- SELECT count(*) FROM products WHERE id = '4f1aa21e-a936-45ad-a8e3-cd7d60aa645a';

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: totaler (forvent: 3.444 - 1 = 3.443 produkter, 4.507 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
