-- ============================================================
-- HAVNENS VIN NAVNE-REPARATION (2026-12-12)
--
-- ÅRSAG: havnens.py's strikse h1-regex missede 31 PDP-sider,
-- hvorefter katalog-titlens SEO-beskrivelser (med \n\n, alt-tekst-
-- blokke og "fra Havnens Vin"-reklame) blev stående som navne.
-- Det blokerede både tvær-butiks billed-backfill og fusion.
--
-- LØSNING: Kuraterede navne udledt af URL-sluggene (renere end
-- initcap: "bapt-clem-s-rhum-blanc..." → "Bapt & Clem's Savanna
-- Rhum Blanc Agricole 48,5% 70 cl"). Efter navnerettelserne
-- genkøres tvær-butiks billed-backfillen.
--
-- NB: navn-omdøbning ændrer IKKE slug (frossen ved insert) —
-- PDP-URLer forbliver stabile.
-- Scraper-fix (h1-blok + og:image med \s+) er allerede lavet i
-- havnens.py til fremtidige scrapes.
-- ============================================================

BEGIN;

-- Kontrol 0: ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM retailers WHERE name = 'Havnens Vin') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? Havnens Vin findes ikke — AFBRUDT';
  END IF;
END $$;

-- Rapport før (hvor mange har ødelagte navne?)
SELECT count(*) AS ramte_foer FROM products
WHERE (name LIKE E'%\n%' OR name LIKE '% – %' OR name LIKE '%fra Havnens Vin%'
       OR name LIKE '%flaske med%' OR name LIKE '%Alt-tekst%')
  AND id IN (SELECT l.product_id FROM product_retailer_links l
             JOIN retailers r ON r.id = l.retailer_id
             WHERE r.name = 'Havnens Vin');

-- ============ NAVNE-RETTELSER (slug-afledt) ============
UPDATE products SET name = 'A.H. Riise 1888 Copenhagen Gold Medal Sample Pack'
WHERE id = '4d91e6da-290d-47a6-abe9-8e5c254c9c7b';

UPDATE products SET name = 'A.H. Riise Black Barrel Navy Spiced'
WHERE id = 'b068b242-9157-4092-ae08-96082495955c';

UPDATE products SET name = 'A.H. Riise Non Plus Ultra Very Rare'
WHERE id = '71a9eb79-6acc-48c0-9b1f-a0326fd6d3ab';

UPDATE products SET name = 'A.H. Riise Signature Master Blender Collection'
WHERE id = '4ff9f140-a256-4c58-95ae-ad3863827d36';

UPDATE products SET name = 'Monsters of Rum Jamaica 58% 70 cl'
WHERE id = '39aac2cd-6533-4f04-bb6c-3f86bb676a52';

UPDATE products SET name = 'Auténtico Nativo 15 Y.O. Panama'
WHERE id = '1982395f-485a-4f55-8209-bedc70ca3326';

UPDATE products SET name = 'Auténtico Nativo XO Panama'
WHERE id = 'bc052203-face-491c-864c-87a606bb88a4';

UPDATE products SET name = 'Bapt & Clem''s Guyane 8 Y.O. 48% 70 cl'
WHERE id = '932f72d3-4090-4333-8787-b55696d38757';

UPDATE products SET name = 'Bapt & Clem''s Panama 10 Y.O. 48,5% 70 cl'
WHERE id = 'efbb300a-d71e-4382-8dfa-2ce27cd10b2d';

UPDATE products SET name = 'Caribbean Bay Navidad Exotic Christmas 35% 50 cl'
WHERE id = '8067cb8a-3e5e-4836-a899-98da1f237546';

UPDATE products SET name = 'Ron Santiago de Cuba 20 Years Old Extra Añejo'
WHERE id = '3446f57f-a48f-441d-8194-8f3fdac638d4';

UPDATE products SET name = 'English Harbour 5 Y.O. Madeira Cask Finish 46% 70 cl'
WHERE id = 'd14d68a5-6be7-4a1b-bb34-e23b7b724f2d';

UPDATE products SET name = 'Espero Caribbean Coconut & Rum gaveæske m/2 glas 40%'
WHERE id = '439d928a-f46e-4c9b-a551-f34c5040f60d';

UPDATE products SET name = 'IPS Jamaica Virgin Oak/Bourbon 57% 70 cl'
WHERE id = '084ab8e8-5e88-4bf5-996e-49fe1ed81ba9';

UPDATE products SET name = 'The Original Islay Rum Port Ellen Inaugural Release 2022 45% 70 cl'
WHERE id = '36b8a7e2-877b-433c-9b8a-28ad4846cc1f';

UPDATE products SET name = 'Monsters of Rum Colombia 58%'
WHERE id = 'adc70cd5-e1bc-482d-afcb-8b159c0a8bc9';

UPDATE products SET name = 'Old St. Croix XO Tribute Reserve 43,8% 70 cl'
WHERE id = '6d2fee2f-dc3d-4826-bf20-463143d79126';

UPDATE products SET name = 'Oliver & Oliver Unhiq X.O. 42% 50 cl'
WHERE id = 'c0877669-e8d9-44ef-bfc6-2d4cf2a81e23';

UPDATE products SET name = 'Stroh 60 100 cl'
WHERE id = 'd1cd938b-f78f-42f5-a192-a1218493db78';

UPDATE products SET name = 'Puntacana Tesoro 38% 70 cl'
WHERE id = 'fe080739-04c7-4bd0-a081-557fbe3bf9e7';

UPDATE products SET name = 'Quorhum Encanto 13 Y.O. Artisanal Rum 40% 70 cl'
WHERE id = '291ce62c-9a31-4400-9bb1-e79f6e681d47';

UPDATE products SET name = 'Quorhum Terra Nova 16 Years Artisanal Rum 40% 70 cl'
WHERE id = '62adb835-42a5-436c-954e-0b88bc586bda';

UPDATE products SET name = 'Bapt & Clem''s Savanna Rhum Blanc Agricole 48,5% 70 cl'
WHERE id = '9b776577-845d-4e43-baef-98f880435b27';

UPDATE products SET name = 'SBS Barbados 2013 Bourbon & Port Cask 52% 70 cl'
WHERE id = '4790a349-0fe4-4be7-ac8d-3a73655e2710';

UPDATE products SET name = 'Stroh 80 Original Inländer Rum 1 liter'
WHERE id = 'ea68fccf-6e5b-4557-8d51-ed50f60b1231';

UPDATE products SET name = 'Stroh Jägertee 1 liter'
WHERE id = 'f72d935e-d873-40a1-83c0-52fa0c3e66a5';

UPDATE products SET name = 'Takamaka Rum Blanc 70 cl'
WHERE id = '8a30ba29-54c3-4773-94c0-61f56ff302a1';

UPDATE products SET name = 'Vesper Reserve Oro Negro 15 Y.O. Prestige XO'
WHERE id = '21df5769-a10a-431c-8c05-9290d39cf0d6';

UPDATE products SET name = 'Vesper Reserve Sundown Edition Sweet XO 70 cl'
WHERE id = 'b39a4fe1-2045-4628-b01f-67d9fe7187e8';

UPDATE products SET name = 'Worthy Park Special Cask Finish Calvados 10 Y.O. 45% 70 cl'
WHERE id = 'ff4ddece-006b-461a-bb62-31f149fbf912';

-- ============ GENKØR TVÆR-BUTIKS BILLED-BACKFILL ============
WITH kandidat AS (
  SELECT DISTINCT ON (lower(regexp_replace(p1.name, '[^a-z0-9æøå]', '', 'g')))
         lower(regexp_replace(p1.name, '[^a-z0-9æøå]', '', 'g')) AS kerne,
         p1.image_url
  FROM products p1
  WHERE p1.image_url IS NOT NULL
)
UPDATE products p2
SET image_url = kandidat.image_url
FROM kandidat
WHERE p2.image_url IS NULL
  AND kandidat.kerne = lower(regexp_replace(p2.name, '[^a-z0-9æøå]', '', 'g'));

-- Kontrol: mangler stadig billede (forventet: kun unikke single-shop)
SELECT p.id, p.name,
       string_agg(DISTINCT r.name, ', ') AS butikker
FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
JOIN retailers r ON r.id = l.retailer_id
JOIN prices pr ON pr.link_id = l.id
     AND pr.scraped_at >= now() - interval '45 days'
     AND pr.in_stock
WHERE p.image_url IS NULL
GROUP BY p.id, p.name
ORDER BY p.name;

-- Kontrol: ingen ødelagte navne tilbage?
SELECT count(*) AS ramte_efter_skal_vaere_0 FROM products
WHERE (name LIKE E'%\n%' OR name LIKE '%Alt-tekst%' OR name LIKE '%fra Havnens Vin%')
  AND id IN (SELECT l.product_id FROM product_retailer_links l
             JOIN retailers r ON r.id = l.retailer_id
             WHERE r.name = 'Havnens Vin');

COMMIT;
