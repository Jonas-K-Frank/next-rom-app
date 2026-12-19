-- FUSIONSRUNDE 8 (Østerbro-mini) — 2026-12-19
-- 15 klynger / 19 tabere + Zafra-reparation + Fanø-gavekasse-kassation + Zafra-orphan.
-- Forudsætninger (VERIFICERET kørt af Jonas): 0-volumen-hygiejne (B) + staging-rettelse (C).
-- Metode: runde 6/7-skabelon — eksplicitte UUID-par, v2-konfliktmodel
-- (ét kanonisk link pr. (klynge, forhandler)), priser flyttes med scraped_at-dedupe,
-- NULL-backfill, slug-fangst til redirects FØR sletning (runde 7-lærereglen).
-- AFVENTER (ikke i dette script — Jonas-etiket-tjek): San Lino Carta de Oro vs
-- "Extra Anejo" (119cef38), Cachaca 51 38% vs "Pirassungo 40%" (ce9762e5),
-- Smugglers "Panama Rum" vs "Panama White oak 40%" (7047c707), Zafra
-- "Master Series 30" vs "Master Reserve 30 år" (4de0875c).

BEGIN;

-- 0) Redirect-fangst (persistent tabel — læses EFTER commit til next.config.ts)
CREATE TABLE IF NOT EXISTS romkat_redirects_20261219 (taber_slug TEXT, keeper_slug TEXT);

-- 1) Klynger: (keeper, taber) — eksplicitte UUID'er, aldrig ILIKE
CREATE TABLE IF NOT EXISTS tmp_f8_pairs (keeper UUID, taber UUID, note TEXT);
TRUNCATE tmp_f8_pairs;
INSERT INTO tmp_f8_pairs VALUES
  -- Zafra Master Reserve 21 (alle butikker; keeper = Østerbro-rækken efter vol-fiks)
  ('c4885f4a-94ba-41af-99ea-f27b0fd1a5b5','3bdef821-3ba7-450e-bb81-3cf4e908a99d','Zafra 21: Kokkens'),
  ('c4885f4a-94ba-41af-99ea-f27b0fd1a5b5','d05e0088-d210-4334-8c37-4b6914ddc768','Zafra 21: V&V + Dahls (abv 49 = taber, keeper-beholding 40)'),
  ('c4885f4a-94ba-41af-99ea-f27b0fd1a5b5','c19f4b0e-ef1e-43be-b5e3-26a1846e0102','Zafra 21: Silkevin'),
  ('c4885f4a-94ba-41af-99ea-f27b0fd1a5b5','a5c4f248-831d-481d-b9ad-50d84e65ab32','Zafra 21: Rombo (navn siger "Series", URL siger master-reserve)'),
  -- Zafra Master Series 30 (keeper har volumen+ABV)
  ('a3a96aaf-025e-4051-af73-a6c59f9fb617','86d96268-261c-4875-bd91-ac300cb58299','Zafra 30: Østerbro NULL-vol'),
  -- Smugglers Treasure The Forbidden Blend
  ('cf4b902b-0ede-440e-88f7-7108d9d18a2c','7128ed21-0682-42ef-b102-2103586d8f7f','Forbidden Blend'),
  ('cf4b902b-0ede-440e-88f7-7108d9d18a2c','82d1ad23-b462-41b5-98d5-242f4ac18f2f','Forbidden Blend (0-vol-rækken)'),
  -- Coloma 15 / Coloma 8
  ('42522ab1-6727-4d17-901d-68979668d6db','f8a4aaa5-d6f7-46f4-87fc-c43f4a1f93b7','Coloma 15'),
  ('6e91b8bf-6e26-4bd8-b140-01da178449ac','d33c1494-ecb9-4ff4-b383-d06219ad70bb','Coloma 8'),
  -- Ron Tepuy Monumento / Destino
  ('c9cbbd5f-0ab0-4c89-adb4-272d434865ad','be0c5b3a-7c02-41f5-ad6a-a6680ac3eb70','Monumento'),
  ('c9cbbd5f-0ab0-4c89-adb4-272d434865ad','59407d78-6aa9-424c-9552-0565de0eb264','Monumento Venezuela-variant'),
  ('51def149-123e-4cff-968f-59e06037a03a','5dcfcab9-dace-40d7-bcc9-5922b8600fd3','Destino'),
  -- Nega Fulo cachaça (41,5% begge)
  ('e0ffe473-35ee-4da9-b472-b3c60936c8a5','2c21b932-e7b3-470a-81cf-73abba9f6a6e','Nega Fulo'),
  -- Goslings Black Seal (IKKE sampak, IKKE Gold Seal)
  ('c0dca2d9-c2ab-4100-9600-5f188d24c29c','d07f8044-f731-4f3e-8d9a-5cf4d94bc115','Black Seal Bermuda-variant'),
  -- Old Pascas White (37,5% begge)
  ('244accbf-20fe-4a71-92fd-fe3102c6a4b8','4c350d15-862d-4144-8e79-c78cb2ef8df2','Old Pascas White'),
  -- Etoh Organic White Rum (42% begge)
  ('9d12b9a6-adb9-4f08-8cce-5052ef4831fb','6b319cbe-55df-44e1-8d23-3b306d49d3fa','Etoh White'),
  -- San Lino Blanca / Carta Blanca (40% begge; keeper har volumen)
  ('d3a3ac53-5c70-4e7c-a104-33e71bb77eb8','c01194dd-c59a-4173-98af-c8d9a99821c5','San Lino Blanca'),
  -- Smugglers samme-land-par (NULL-vol-dubletter fra 0-volumen-fælden)
  ('19340188-e60d-4ff1-8a46-ca2b6a15326e','368a9a2d-35ff-4188-9f3e-c75bf19206f6','Smugglers Jamaica'),
  ('d26447c5-520c-4a6a-80fd-4ad8d4feebbd','bdc801e6-5d91-4d4e-8b5c-70f5e9024470','Smugglers Panama'),
  ('e4ca644a-8940-42d9-84a4-6ba92243abbf','cc51b796-5e16-4867-ae3e-f7485687f9c5','Smugglers Barbados');

-- 2) Slug-fangst FØR sletning (runde 7-lærereglen — tabere kan ikke slås op bagefter)
INSERT INTO romkat_redirects_20261219
SELECT DISTINCT p.slug, k.slug
FROM tmp_f8_pairs f
JOIN products p ON p.id = f.taber
JOIN products k ON k.id = f.keeper;

-- 3) Zafra-reparation: FJERN linkløs orphan FØR vol-fiks (ellers unique name+volume-kollision)
DELETE FROM products
WHERE id = '9c004bcf-5944-4315-8ea4-e6b6f41984c6'
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = products.id);

-- 4) Zafra vol-fiks: 210000 -> 7000 (70 cl; importen kørte med den uformede fil)
UPDATE products
SET volume_ml = 7000
WHERE id = 'c4885f4a-94ba-41af-99ea-f27b0fd1a5b5' AND volume_ml = 210000;

-- 5) NULL-backfill på keepere (volume, abv, billede) fra tabere
UPDATE products k SET
  volume_ml = COALESCE(k.volume_ml,
    (SELECT t.volume_ml FROM tmp_f8_pairs f JOIN products t ON t.id = f.taber
     WHERE f.keeper = k.id AND t.volume_ml IS NOT NULL LIMIT 1)),
  abv = COALESCE(k.abv,
    (SELECT t.abv FROM tmp_f8_pairs f JOIN products t ON t.id = f.taber
     WHERE f.keeper = k.id AND t.abv IS NOT NULL LIMIT 1)),
  image_url = COALESCE(k.image_url,
    (SELECT t.image_url FROM tmp_f8_pairs f JOIN products t ON t.id = f.taber
     WHERE f.keeper = k.id AND t.image_url IS NOT NULL LIMIT 1))
WHERE k.id IN (SELECT keeper FROM tmp_f8_pairs);

-- 6) v2-konfliktmodel: byg HELE klyngens link-univers pr. (klynge, forhandler)
CREATE TABLE IF NOT EXISTS tmp_f8_links (keeper_id UUID, retailer_id UUID, canonical_link UUID, extra_link UUID);
TRUNCATE tmp_f8_links;

INSERT INTO tmp_f8_links (keeper_id, retailer_id, canonical_link, extra_link)
WITH cluster AS (
  SELECT keeper AS keeper_id, taber AS member_id FROM tmp_f8_pairs
  UNION
  SELECT keeper, keeper FROM tmp_f8_pairs
),
link_universe AS (
  SELECT c.keeper_id, l.id AS link_id, l.retailer_id, l.product_id,
         (SELECT COUNT(*) FROM prices pr WHERE pr.link_id = l.id) AS nprices
  FROM cluster c
  JOIN product_retailer_links l ON l.product_id = c.member_id
),
ranked AS (
  SELECT *,
    row_number() OVER (PARTITION BY keeper_id, retailer_id
      ORDER BY (product_id = keeper_id) DESC, nprices DESC, link_id) AS rn
  FROM link_universe
)
SELECT a.keeper_id, a.retailer_id, a.link_id, b.link_id
FROM ranked a
JOIN ranked b ON b.keeper_id = a.keeper_id AND b.retailer_id = a.retailer_id AND b.rn > 1
WHERE a.rn = 1;

-- 7) Flyt priser fra ekstra- til kanoniske links (dedupe pr. scraped_at)
INSERT INTO prices (link_id, price, in_stock, scraped_at)
SELECT c.canonical_link, pr.price, pr.in_stock, pr.scraped_at
FROM tmp_f8_links c
JOIN prices pr ON pr.link_id = c.extra_link
WHERE NOT EXISTS (
  SELECT 1 FROM prices x
  WHERE x.link_id = c.canonical_link AND x.scraped_at = pr.scraped_at
);

-- 8) Ryd ekstra-links (inkl. resterende priser = samme-dags-dubletter per konstruktion)
DELETE FROM prices WHERE link_id IN (SELECT extra_link FROM tmp_f8_links);
DELETE FROM product_retailer_links WHERE id IN (SELECT extra_link FROM tmp_f8_links);

-- 9) Flyt alle tilbageværende taber-links til keeperen
UPDATE product_retailer_links l
SET product_id = f.keeper
FROM tmp_f8_pairs f
WHERE l.product_id = f.taber;

-- 10) Fanø gavekasse (2 flasker) — multi-flaske-kassation, INGEN redirect (patridom-præcedens)
DELETE FROM prices WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id = '7352df37-ce4b-495b-83b2-c8fc516af946'
);
DELETE FROM product_retailer_links
WHERE product_id = '7352df37-ce4b-495b-83b2-c8fc516af946';
DELETE FROM products
WHERE id = '7352df37-ce4b-495b-83b2-c8fc516af946'
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = products.id);

-- 11) Slet taber-produkterne
DELETE FROM products
WHERE id IN (SELECT taber FROM tmp_f8_pairs)
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = products.id);

COMMIT;

-- KONTROLLER (kør hver for sig, frisk tab):
-- K1: 0 tabere tilbage, 0 dovende links globalt
SELECT
  (SELECT COUNT(*) FROM products WHERE id IN (SELECT taber FROM tmp_f8_pairs)) AS tabere_tilbage,
  (SELECT COUNT(*) FROM product_retailer_links l
     WHERE l.id NOT IN (SELECT pr.link_id FROM prices pr GROUP BY pr.link_id)) AS doevende_links;

-- K2: totaler (forvent: produkter -21, links uændret minus gavekasse-links)
SELECT (SELECT COUNT(*) FROM products) AS produkter,
       (SELECT COUNT(*) FROM product_retailer_links) AS links;

-- K3: tvær-butiks-tal (forvent stigning)
SELECT COUNT(*) FROM products p
WHERE (SELECT COUNT(DISTINCT l.retailer_id) FROM product_retailer_links l
       WHERE l.product_id = p.id) > 1;

-- K4: redirect-listen til next.config.ts (kopier resultatet til Vibe)
SELECT taber_slug, keeper_slug FROM romkat_redirects_20261219 ORDER BY taber_slug;

-- K5: Zafra-kontrol: én række, 70 cl, med hele familien
SELECT p.name, p.volume_ml, p.abv, COUNT(DISTINCT l.retailer_id) AS forhandlere
FROM products p
LEFT JOIN product_retailer_links l ON l.product_id = p.id
WHERE p.name ILIKE '%zafra%21%'
GROUP BY p.id, p.name, p.volume_ml, p.abv;

DROP TABLE IF EXISTS tmp_f8_pairs;
DROP TABLE IF EXISTS tmp_f8_links;
