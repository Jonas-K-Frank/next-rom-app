-- Oprydning fase 2 (2026-12-28): de 14 re-import-genskabte whisky.dk-produkter
--
-- Alle 14 blev bevidst slettet i fusionsrunde 7-10 eller multi-flaske-rydningerne
-- EFTER at whisky_dk_import.sql blev genereret (2026-12-05). Gen-importen af den
-- gamle fil genskabte dem (LEVEREGLEN i PLAYBOOK.md om gamle filer).
--
-- Kategorier (Jonas' egne præcedenser):
--  - 7 julekalendere/smagekasser/samples = multi-flaske, ikke-hel-flaske
--  - 2 navnevarianter (Captain Morgan Caribbean White, Bombarda m. stativ)
--    = fusionstabere; de kanoniske produkter har allerede whisky.dk-prisen
--
-- Kørsel:
--   psql -w -v ON_ERROR_STOP=1 --single-transaction \
--     -f scripts/fusion/cleanup_20261228_reimport_phase2.sql

BEGIN;

SELECT 'FOER' AS fase,
       (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links,
       (SELECT count(*) FROM prices) AS priser;

-- Sikkerhedstempel: produkterne SKAL være oprettet i dag (re-import-testen).
-- Rækker uden dette stempel afbryder scriptet (så en fremtidig genkørsel
-- aldrig kan ramme reelle produkter med samme id'er — teoretisk umuligt,
-- men vagten koster ingenting).
DO $$
DECLARE
  n int;
BEGIN
  SELECT count(*) INTO n FROM products
  WHERE id IN (
    'aafef9aa-bfa3-4d76-bf12-ca32f51bd369','12869e58-b9da-41f7-9cda-b92e9a9bcf91',
    '102f0213-0552-40d2-90d6-f848cbe0c5d3','5ca7bde8-eb78-4b0a-8526-a0daa1b2672f',
    'ed9e71df-4854-40ae-93ac-9b35fa32a668',
    'a6964128-3277-4843-a3ba-1392ef9e0644','64974e8c-0a52-4a64-8844-6f5bc7917be4',
    '022b4caa-295c-4958-9d75-2d668e13ea65','427a39f6-5cd1-4472-add4-af58498ac92e',
    '57ce1615-f548-40fa-8db4-9b54e4ae0c8c','b6b1a1f8-931b-45e2-a322-0e3967443c99',
    'b68dfe3b-bbe1-4780-afbc-6b7f73d715b3','e47bf2cb-3ec5-4b94-95ee-5c1ab252b8a3'
  )
  AND created_at < TIMESTAMPTZ '2026-12-28';
  IF n > 0 THEN
    RAISE EXCEPTION 'VAGT: % af de 14 produkter er IKKE oprettet i dag — afbryder uden ændringer', n;
  END IF;
END $$;

DELETE FROM prices
WHERE link_id IN (
  SELECT l.id FROM product_retailer_links l
  WHERE l.product_id IN (
    'aafef9aa-bfa3-4d76-bf12-ca32f51bd369','12869e58-b9da-41f7-9cda-b92e9a9bcf91',
    '102f0213-0552-40d2-90d6-f848cbe0c5d3','5ca7bde8-eb78-4b0a-8526-a0daa1b2672f',
    'ed9e71df-4854-40ae-93ac-9b35fa32a668',
    'a6964128-3277-4843-a3ba-1392ef9e0644','64974e8c-0a52-4a64-8844-6f5bc7917be4',
    '022b4caa-295c-4958-9d75-2d668e13ea65','427a39f6-5cd1-4472-add4-af58498ac92e',
    '57ce1615-f548-40fa-8db4-9b54e4ae0c8c','b6b1a1f8-931b-45e2-a322-0e3967443c99',
    'b68dfe3b-bbe1-4780-afbc-6b7f73d715b3','e47bf2cb-3ec5-4b94-95ee-5c1ab252b8a3'
  )
);

DELETE FROM product_retailer_links
WHERE product_id IN (
  'aafef9aa-bfa3-4d76-bf12-ca32f51bd369','12869e58-b9da-41f7-9cda-b92e9a9bcf91',
  '102f0213-0552-40d2-90d6-f848cbe0c5d3','5ca7bde8-eb78-4b0a-8526-a0daa1b2672f',
  'ed9e71df-4854-40ae-93ac-9b35fa32a668',
  'a6964128-3277-4843-a3ba-1392ef9e0644','64974e8c-0a52-4a64-8844-6f5bc7917be4',
  '022b4caa-295c-4958-9d75-2d668e13ea65','427a39f6-5cd1-4472-add4-af58498ac92e',
  '57ce1615-f548-40fa-8db4-9b54e4ae0c8c','b6b1a1f8-931b-45e2-a322-0e3967443c99',
  'b68dfe3b-bbe1-4780-afbc-6b7f73d715b3','e47bf2cb-3ec5-4b94-95ee-5c1ab252b8a3'
);

DELETE FROM products
WHERE id IN (
  'aafef9aa-bfa3-4d76-bf12-ca32f51bd369','12869e58-b9da-41f7-9cda-b92e9a9bcf91',
  '102f0213-0552-40d2-90d6-f848cbe0c5d3','5ca7bde8-eb78-4b0a-8526-a0daa1b2672f',
  'ed9e71df-4854-40ae-93ac-9b35fa32a668',
  'a6964128-3277-4843-a3ba-1392ef9e0644','64974e8c-0a52-4a64-8844-6f5bc7917be4',
  '022b4caa-295c-4958-9d75-2d668e13ea65','427a39f6-5cd1-4472-add4-af58498ac92e',
  '57ce1615-f548-40fa-8db4-9b54e4ae0c8c','b6b1a1f8-931b-45e2-a322-0e3967443c99',
  'b68dfe3b-bbe1-4780-afbc-6b7f73d715b3','e47bf2cb-3ec5-4b94-95ee-5c1ab252b8a3'
);

SELECT 'EFTER' AS fase,
       (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links,
       (SELECT count(*) FROM prices) AS priser,
       (SELECT count(*) FROM products p
          WHERE p.created_at >= TIMESTAMPTZ '2026-12-28'
            AND EXISTS (SELECT 1 FROM product_retailer_links l
                         WHERE l.product_id = p.id)) AS reimport_rest;

COMMIT;
