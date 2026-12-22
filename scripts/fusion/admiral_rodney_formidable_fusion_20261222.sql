-- FUSION: Admiral Rodney HMS Formidable (Saint Lucia, 70 cl, 40 %) — 2026-12-22
-- Bucket A #20 fra fusion_candidates_triage_20261221.md.
-- Keeper: 8be065c9 (Uhrskov + Whisky.dk, 700/40, har beskrivelse)
-- Taber:  525fb079 (Whiskyeksperten). Ingen butiksoverlap.
-- NB: Monarch/Princessa/Royal Oak er FORSKELLIGE skibe — rør dem ikke!

BEGIN;

-- 1) Vagt: keeper + taber ufuseret
DO $$
DECLARE k int; t int;
BEGIN
  SELECT count(*) INTO k FROM products WHERE id = '8be065c9-e3b0-478f-b59b-e86e9cce4b74';
  SELECT count(*) INTO t FROM products WHERE id = '525fb079-bb25-4e8a-8767-e36b36942158';
  IF k <> 1 OR t <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: k=% t=%', k, t;
  END IF;
END $$;

-- 2) Flyt taberens link (med pris-historik) til keeperen
UPDATE product_retailer_links SET product_id = '8be065c9-e3b0-478f-b59b-e86e9cce4b74'
WHERE product_id = '525fb079-bb25-4e8a-8767-e36b36942158';

-- 3) Slet taber-produktet (nu uden links)
DELETE FROM products WHERE id = '525fb079-bb25-4e8a-8767-e36b36942158';

-- 4) Kurater keeper-navnet (butiks-jargon "St. Lucia Rom 70 cl 40%" ud)
UPDATE products
SET name = 'Admiral Rodney HMS Formidable'
WHERE id = '8be065c9-e3b0-478f-b59b-e86e9cce4b74';

COMMIT;

-- ===== KONTROLLER (kør hver for sig) =====

-- K1: keeper = 1 produkt, 3 links (Whiskyeksperten + Uhrskov + Whisky.dk), 700 ml, 40 %, kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '8be065c9-e3b0-478f-b59b-e86e9cce4b74';

-- K2: taber væk (skal give 0)
-- SELECT count(*) FROM products WHERE id = '525fb079-bb25-4e8a-8767-e36b36942158';

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id WHERE pr.id IS NULL;

-- K4: totaler (forvent: 3.509 - 1 = 3.508 produkter, 4.516 links uændret)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
