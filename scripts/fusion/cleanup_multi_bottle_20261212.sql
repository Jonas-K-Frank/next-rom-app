-- Rydning af 25 dovende links (2026-12-12) — multi-flaske-produkter,
-- gavekort og én udfaset limited edition (Hampden Cognac Cask, Juuls).
-- Baggrund: fusionsrunde 5 sluttede med "0 dovende"; listen fra 2026-12-12
-- afslørede 25 gamle links uden ENKESTE pris-observation. 24 af dem er
-- julekalendere/smagekasser/gaveæsker/gavekort (ældre end Barlife-reglen
-- 2026-12-07), 1 er en udfaset Juuls-limited edition uden fremtidige priser.
-- Centraliseret EXCLUDE_NAME-filter er nu i common.py, så genindførsel
-- ved næste månedlige runde er blokeret for ALLE scrapere.
--
-- SIKKERHED: link-DELETE rammer KUN links uden priser (dovende).
-- Produkt-DELETE har NOT EXISTS-linkvagt, så produkter med levende links
-- hos andre forhandlere bliver aldrig slettet. Gaveæske m/ 2 glas
-- (Don Papa/Planteray/Brugal-aftalen) berøres IKKE — kun x-pak-varianter.

BEGIN;

-- Trin 1: slet de dovende links (de har ingen priser at flytte)
DELETE FROM product_retailer_links l
WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id)
  AND (
    l.product_id IN (SELECT p.id FROM products p WHERE
        p.name ILIKE '%julekalender%' OR p.name ILIKE '%adventskalender%'
     OR p.name ILIKE '%romjulekalender%' OR p.name ILIKE '%christmas calendar%'
     OR p.name ILIKE '%smagekasse%'
     OR p.name = 'Gavekort'
     OR p.name ILIKE '%24 days of rum%'
     OR p.name ILIKE '%24 treasures%'
     OR p.name ILIKE '%oh holy%'
     OR p.name ILIKE '%gaveæske 3x20cl%'
     OR p.name ILIKE '%gaveæske 3x5cl%')
    OR l.product_url ILIKE '%hampden-2-y-o-2024%'
  );

-- Trin 2: slet de nu linkløse produkter (kun mønker-matchede, kun uden links)
DELETE FROM products p
WHERE (   p.name ILIKE '%julekalender%' OR p.name ILIKE '%adventskalender%'
       OR p.name ILIKE '%romjulekalender%' OR p.name ILIKE '%christmas calendar%'
       OR p.name ILIKE '%smagekasse%'
       OR p.name = 'Gavekort'
       OR p.name ILIKE '%24 days of rum%'
       OR p.name ILIKE '%24 treasures%'
       OR p.name ILIKE '%oh holy%'
       OR p.name ILIKE '%gaveæske 3x20cl%'
       OR p.name ILIKE '%gaveæske 3x5cl%')
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol (forvent 0 / 0 — ellers ROLLBACK og undersøg!)
SELECT (SELECT COUNT(*) FROM product_retailer_links l
        WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id)) AS dovende,
       (SELECT COUNT(*) FROM products p
        WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l
                          WHERE l.product_id = p.id)) AS forlaedreloese;

-- Kontrol 2: forventede slut-tal (ca. 3.549 produkter / 3.886 links / 229 tværbutik)
SELECT (SELECT COUNT(*) FROM products) AS produkter,
       (SELECT COUNT(*) FROM product_retailer_links) AS links,
       (SELECT COUNT(*) FROM (SELECT l.product_id FROM product_retailer_links l
        GROUP BY l.product_id HAVING COUNT(DISTINCT l.retailer_id) > 1) x) AS tvaerbutik;

COMMIT;  -- KUN hvis kontrol 1 viser 0/0 — ellers: ROLLBACK;
