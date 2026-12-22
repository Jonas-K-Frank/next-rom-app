-- FUSION: Admiral Rodney-flåden (Saint Lucia, 70 cl, 40 %) — 2026-12-22
-- Tre skibe, hver delt i to rækker (bucket A-fund via Jonas' Royal Oak-øje).
-- NB: HMS Formidable har sit eget script klar (admiral_rodney_formidable_fusion_20261222.sql) — KØR DET FØRST.
-- Officer's Release No.2 og "Saint Lucia Distillers Admiral Rodney" (Kokkens, uidentificeret
-- generisk navn — skal ID'es via etiketbillede før eventuel fusion) røres IKKE.

BEGIN;

-- 1) Vagt: alle 6 rækker ufuseret
DO $$
DECLARE a1 int; b1 int; a2 int; b2 int; a3 int; b3 int;
BEGIN
  SELECT count(*) INTO a1 FROM products WHERE id = '35afb2df-090f-42ab-8519-d2ed8b498c68';
  SELECT count(*) INTO b1 FROM products WHERE id = '137f2728-d5cc-4111-ab10-8c72caed6f90';
  SELECT count(*) INTO a2 FROM products WHERE id = '29131968-734f-48d8-8e4b-fd60cdb62831';
  SELECT count(*) INTO b2 FROM products WHERE id = '26254d9a-1e51-4f68-92ac-ab3dc2c1a6a2';
  SELECT count(*) INTO a3 FROM products WHERE id = '8b7c2ff8-3aa6-4b09-a2fa-e79d70356484';
  SELECT count(*) INTO b3 FROM products WHERE id = 'a334b8ef-2263-4760-9ab9-77b918d5d093';
  IF a1 <> 1 OR b1 <> 1 OR a2 <> 1 OR b2 <> 1 OR a3 <> 1 OR b3 <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: a1=% b1=% a2=% b2=% a3=% b3=%', a1, b1, a2, b2, a3, b3;
  END IF;
END $$;

-- 2) ROYAL OAK: keeper 35afb2df (4 links, 700/40) ← taber 137f2728 (2 links)
UPDATE product_retailer_links SET product_id = '35afb2df-090f-42ab-8519-d2ed8b498c68'
WHERE product_id = '137f2728-d5cc-4111-ab10-8c72caed6f90';
DELETE FROM products WHERE id = '137f2728-d5cc-4111-ab10-8c72caed6f90';
UPDATE products SET name = 'Admiral Rodney HMS Royal Oak'
WHERE id = '35afb2df-090f-42ab-8519-d2ed8b498c68';

-- 3) MONARCH: keeper 29131968 (2 links, 700/40) ← taber 26254d9a (2 links, vol NULL)
UPDATE product_retailer_links SET product_id = '29131968-734f-48d8-8e4b-fd60cdb62831'
WHERE product_id = '26254d9a-1e51-4f68-92ac-ab3dc2c1a6a2';
DELETE FROM products WHERE id = '26254d9a-1e51-4f68-92ac-ab3dc2c1a6a2';
UPDATE products SET name = 'Admiral Rodney HMS Monarch'
WHERE id = '29131968-734f-48d8-8e4b-fd60cdb62831';

-- 4) PRINCESSA: keeper 8b7c2ff8 (4 links, vol NULL) ← taber a334b8ef (2 links, 700/40)
--    Keeperen har flest links men mangler volumen → arver 700 fra taberen.
UPDATE product_retailer_links SET product_id = '8b7c2ff8-3aa6-4b09-a2fa-e79d70356484'
WHERE product_id = 'a334b8ef-2263-4760-9ab9-77b918d5d093';
DELETE FROM products WHERE id = 'a334b8ef-2263-4760-9ab9-77b918d5d093';
UPDATE products SET name = 'Admiral Rodney HMS Princessa', volume_ml = 700
WHERE id = '8b7c2ff8-3aa6-4b09-a2fa-e79d70356484';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: de tre skibe — Royal Oak 6 links, Monarch 4 links, Princessa 6 links, alle 700/40 + kuraterede navne
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id IN (
--   '35afb2df-090f-42ab-8519-d2ed8b498c68',
--   '29131968-734f-48d8-8e4b-fd60cdb62831',
--   '8b7c2ff8-3aa6-4b09-a2fa-e79d70356484');

-- K2: tabere væk (skal give 0)
-- SELECT count(*) FROM products WHERE id IN (
--   '137f2728-d5cc-4111-ab10-8c72caed6f90',
--   '26254d9a-1e51-4f68-92ac-ab3dc2c1a6a2',
--   'a334b8ef-2263-4760-9ab9-77b918d5d093');

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: totaler (forvent MED Formidable-fusion kørt først: 3.508 - 3 = 3.505 produkter, 4.516 links)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
