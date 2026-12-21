-- FUSION: Santiago de Cuba 12 År (2026-12-21, fundet via Jonas-screenshot af dublet på forsiden)
-- Keeper: 0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec "Ron Santiago de Cuba 12 år Extra Anejo Cuba Rom 70 cl 40%" (3 links: Rombo, Uhrskov, Whisky.dk)
-- Taber:  fc99b58f-0078-4ef7-bc3e-4021f484c9cd "Santiago de Cuba 12 År" (1 link: Whiskyeksperten)
-- Begge 700 ml / 40,0 % — samme flaske (Extra Anejo = 12 års-kategorien, navnet er Uhrskov/Rombo-stil).
-- Ingen butiksoverlap → ingen konflikt-links; simpel link-flytning er nok.
-- Keeper-navn KURATERES til rene "Santiago de Cuba 12 År" (renderes på PDP/kort);
-- slug forbliver FROSEN (rom-santiago-de-cuba-12-ar-extra-anejo-cuba-rom) — URL-stabilitet er trigger-designet.

BEGIN;

-- 1) Vagt: begge rækker findes og er stadig ufuseret (afbryder ved tom/tom)
DO $$
DECLARE
  k_count int; t_count int;
BEGIN
  SELECT count(*) INTO k_count FROM products WHERE id = '0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec';
  SELECT count(*) INTO t_count FROM products WHERE id = 'fc99b58f-0078-4ef7-bc3e-4021f484c9cd';
  IF k_count <> 1 OR t_count <> 1 THEN
    RAISE EXCEPTION 'VAGT FEJLEDE: keeper=%, taber=% — kør ikke videre, tjek id''er', k_count, t_count;
  END IF;
END $$;

-- 2) Flyt Whiskyeksperten-linket (og dermed automatisk dets pris-historik) til keeperen
UPDATE product_retailer_links
SET product_id = '0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec'
WHERE product_id = 'fc99b58f-0078-4ef7-bc3e-4021f484c9cd';

-- 3) Slet taber-produktet (NU uden links — ingen FK-levninger)
DELETE FROM products WHERE id = 'fc99b58f-0078-4ef7-bc3e-4021f484c9cd';

-- 4) Kurater keeper-navnet (rengjort, uden volumen/ABV — cleanDisplayName klører resten i frontend)
UPDATE products
SET name = 'Santiago de Cuba 12 År'
WHERE id = '0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec';

COMMIT;

-- ===== KONTROLLER (kør hver for sig i hver sin query — supabase-ui viser kun sidste resultat) =====

-- K1: ét produkt, 4 forhandlere, 700/40, kurateret navn
-- SELECT p.name, p.slug, p.volume_ml, p.abv,
--        (SELECT count(*) FROM product_retailer_links l WHERE l.product_id = p.id) AS links
-- FROM products p WHERE p.id = '0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec';

-- K2: taber væk (skal give 0)
-- SELECT count(*) FROM products WHERE id = 'fc99b58f-0078-4ef7-bc3e-4021f484c9cd';

-- K3: ingen dovende links (skal give 0)
-- SELECT count(*) FROM product_retailer_links l
-- LEFT JOIN prices pr ON pr.link_id = l.id
-- WHERE pr.id IS NULL;

-- K4: totaler (forvent: 3.525 produkter efter denne fusion)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;
