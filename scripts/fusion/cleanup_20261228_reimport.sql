-- Oprydning efter re-import-test af gamle filer (2026-12-28)
--
-- Baggrund: import_shop.sh-test af DAHLS + WHISKY.DK december-filene.
-- import_shop er idempotent på (link, scraped_at), MEN:
--  1) De 2 whisky.dk ikke-produkter (Mojito-opskrift + blogindlæg) var
--     manuelt slettet efter import — filen genskabte dem.
--  2) Fusions-tabere fra runde 7-10 var slettet — staging-rækker uden
--     matchende produkt blev oprettet som nye forældreløse produkter
--     (299 forældreløse mod 24 kendte historiske).
--
-- LEVEREGLE (til PLAYBOOK): genimportér ALDRIG filer fra en tidligere
-- scrape-runde — de er genereret FØR fusionsrunder/rydninger og genskaber
-- det, der er blevet fusioneret/slettet. En fil hører til sin egen runde.
--
-- Kørsel (temp-tabeller virker fint her — psql holder ÉN session, i modsætning
-- til Supabase-editoren):
--   psql "$DATABASE_URL" -w -v ON_ERROR_STOP=1 --single-transaction \
--     -f scripts/fusion/cleanup_20261228_reimport.sql

BEGIN;

-- Kontrol FØR: totaler
SELECT 'FOER' AS fase,
       (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links,
       (SELECT count(*) FROM prices) AS priser,
       (SELECT count(*) FROM products p
          WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l
                             WHERE l.product_id = p.id)) AS forældreløse;

-- 1) De to ikke-produkter: slet priser -> links -> produkter (kun hvis
--    produktet nu er helt link-løst, så et eventuelt andet forhandlers
--    link til samme produkt ikke røres).
CREATE TEMP TABLE romkat_del_links AS
SELECT id, product_id
FROM product_retailer_links
WHERE product_url IN (
  'https://www.whisky.dk/shop/mojito-opskrift-17860p.html',
  'https://www.whisky.dk/shop/to-gode-kammerater-20261p.html'
);

DELETE FROM prices
WHERE link_id IN (SELECT id FROM romkat_del_links);

DELETE FROM product_retailer_links
WHERE id IN (SELECT id FROM romkat_del_links);

DELETE FROM products p
WHERE p.id IN (SELECT product_id FROM romkat_del_links)
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l
                   WHERE l.product_id = p.id);

DROP TABLE romkat_del_links;

-- 2) Dagens genindførte forældreløse: produkter oprettet i forbindelse med
--    re-import-testen (created_at = insert-tid; de historiske 24 forældreløse
--    har gamle created_at og røres IKKE — de har deres egen sær-rydnings-opgave).
-- NB: Hvis denne fil køres senere end 2026-12-28, skal datoen justeres nedad,
--     så den dækker hele re-import-dagen, men ALDRIG datoer før fusionsrunde 10.
DELETE FROM products p
WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l
                   WHERE l.product_id = p.id)
  AND p.created_at >= TIMESTAMPTZ '2026-12-28 00:00:00+00';

-- Kontrol EFTER: totaler + rest-forældreløse (forventet: de 24 historiske)
SELECT 'EFTER' AS fase,
       (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links,
       (SELECT count(*) FROM prices) AS priser,
       (SELECT count(*) FROM products p
          WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l
                             WHERE l.product_id = p.id)) AS forældreløse;

-- Kontrol: ingen af de 2 URLer findes længere
SELECT count(*) AS resturler
FROM product_retailer_links
WHERE product_url IN (
  'https://www.whisky.dk/shop/mojito-opskrift-17860p.html',
  'https://www.whisky.dk/shop/to-gode-kammerater-20261p.html'
);
-- Forventet: 0

COMMIT;
