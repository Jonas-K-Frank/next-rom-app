-- ============================================================
-- KJÆR & SOMMERFELDT NAVNE-REPARATION (2026-12-12)
--
-- ÅRSAG: Kj&S's JSON-LD "name" mangler ofte brandet ("12 YO Rum"
-- i stedet for "El Dorado 12 YO Rum") — brandet står kun i
-- URL-sluggen. Produkterne kunne derfor aldrig matches af
-- auto-fusion eller kandidat-queries (fusionsrunde 6 blinde plet).
--
-- LØSNING: Omdøb alle Kj&S-produkter, der KUN har ét link (dvs.
-- ufusionerede enkeltbutiksprodukter), til navn udledt af
-- URL-sluggen: /rom/el-dorado-12-yo-rum/ → "El Dorado 12 YO Rum".
-- Guard: kun når slug-navnet reelt adskiller sig fra nuværende navn.
--
-- Efter kørsel: kandidat-queries vil nu se dem — fusions-supplement
-- følger separat. Scraper-fix (navn fra slug) sikrer fremtidige
-- gen-scrapes.
--
-- NB: Navne-omdøbning ændrer IKKE slug (frossen ved insert) —
-- eksisterende PDP-URLer forbliver stabile.
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM retailers WHERE name LIKE '%Kjær & Sommerfeldt%') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? Kjær & Sommerfeldt findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE kjs_repair AS
SELECT l.product_id, p.name AS gammel_navn, l.product_url,
       regexp_replace(
         initcap(replace(substring(l.product_url from '/rom/([^/]+)/p-'), '-', ' ')),
         '\myo\M', 'YO', 'g') AS nyt_navn
FROM product_retailer_links l
JOIN products p ON p.id = l.product_id
JOIN retailers r ON r.id = l.retailer_id
WHERE r.name LIKE '%Kjær & Sommerfeldt%'
  AND l.product_url LIKE '%/rom/%/p-%'
  AND (SELECT count(*) FROM product_retailer_links x
       WHERE x.product_id = l.product_id) = 1
  AND lower(regexp_replace(
        initcap(replace(substring(l.product_url from '/rom/([^/]+)/p-'), '-', ' ')),
        '\myo\M', 'YO', 'g')) <> lower(p.name);

SELECT count(*) AS antal_omdoebte FROM kjs_repair;

UPDATE products p
SET name = rep.nyt_navn
FROM kjs_repair rep
WHERE p.id = rep.product_id;

-- Rapport: gammelt → nyt navn (gennemgå listen!)
SELECT gammel_navn, nyt_navn, product_url
FROM kjs_repair
ORDER BY nyt_navn;

COMMIT;
