-- Vinen & Co import (staging) - 23 rom
-- Genereret af scripts/scrape/ - scraped_at 2026-12-12
-- Koer: 1) hele denne fil, 2) SELECT * FROM import_shop('Vinen & Co', 'https://vinenogco.dk', 'stg_vinenogco_dk', 'Rom');
-- SmartWeb sitemap -> /shop/7-spiritus/ sider -> rom-detekteret via /shop/42-rom/-markør. in_stock=TRUE antaget. PRIS-VALIDERING: ens priser = teaser-fælde — tjek antal forskellige.

CREATE TABLE IF NOT EXISTS stg_vinenogco_dk (
    name TEXT,
    url TEXT,
    price_dkk NUMERIC,
    in_stock BOOLEAN NOT NULL,
    volume_cl NUMERIC,
    abv NUMERIC,
    image_url TEXT,
    description TEXT,
    scraped_at TIMESTAMPTZ NOT NULL
);

-- Standard: tøm staging før hver gen-import, så gamle rækker aldrig blandes med nye.
TRUNCATE stg_vinenogco_dk;
ALTER TABLE stg_vinenogco_dk ENABLE ROW LEVEL SECURITY;

INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Ron Zacapa Solera 23', 'https://vinenogco.dk/shop/7-spiritus/229-ron-zacapa-solera-23/', 399.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/Produktbilleder/Spiritus/_thumbs/ron-zacapa-23-solera-23.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DAVIDSEN''S X.O. BLACK LABEL RUM, BLEND 15', 'https://vinenogco.dk/shop/7-spiritus/407-davidsens-xo-black-label-rum-blend-15/', 289.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/Produktbilleder/Spiritus/_thumbs/DAVIDSENs-XO-BLACK-LABEL-RUM-BLEND-15.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DAVIDSEN''S X.O. BLUE LABEL RUM, BLEND 22', 'https://vinenogco.dk/shop/7-spiritus/408-davidsens-xo-blue-label-rum-blend-22/', 339.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/Produktbilleder/Spiritus/_thumbs/DAVIDSENS-XO-BLUE-LABEL-RUM-BLEND-22.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Admiral Rodney HMS Princessa', 'https://vinenogco.dk/shop/7-spiritus/483-admiral-rodney-hms-princessa/', 379.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/Produktbilleder/Spiritus/_thumbs/Admiral-Rodney-HMS-Princessa.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Admiral Rodney HMS Royal Oak', 'https://vinenogco.dk/shop/7-spiritus/484-admiral-rodney-hms-royal-oak/', 499.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/Produktbilleder/Spiritus/_thumbs/Admiral-Rodney-HMS-Royal-Oak.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Diplomático Reserva Exclusiva', 'https://vinenogco.dk/shop/7-spiritus/538-diplomaacutetico-reserva-exclusiva-/', 299.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Diploma769tico-Reserva-Exclusiva-Rom_.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Compañero Elixir Orange', 'https://vinenogco.dk/shop/7-spiritus/724-compantildeero-elixir-orange/', 369.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Ron-Compaero_Elixir-Orange.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Patridom XO Ltd. Tawny Port Cask Finish', 'https://vinenogco.dk/shop/7-spiritus/727-patridom-xo-ltd-tawny-port-cask-finish/', 625.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Patridom-Limited_Tawny-Port-Finish.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Patridom XO Ltd. Cognac Cask Finish', 'https://vinenogco.dk/shop/7-spiritus/728-patridom-xo-ltd-cognac-cask-finish/', 615.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Patridom-Limited_Cognac-cask-Finish-1.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Patridom Elixir de Ron', 'https://vinenogco.dk/shop/7-spiritus/729-patridom-elixir-de-ron/', 195.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Patridom_Elixir-de-Ron.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('La Maison Du Rhum Guatemala Solera 10', 'https://vinenogco.dk/shop/7-spiritus/749-la-maison-du-rhum-guatemala-solera-10/', 559.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/DUG510_La-Maison-du-Rhum_Guatemala_Batch-5.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Worthy Park Single Estate Reserve', 'https://vinenogco.dk/shop/7-spiritus/750-worthy-park-single-estate-reserve/', 495.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Worthy40_Worthy-Park_Single-Estate-Reserve.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('La Maison Du Rhum Guatemala Solera 15', 'https://vinenogco.dk/shop/7-spiritus/751-la-maison-du-rhum-guatemala-solera-15/', 500.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/DUG370_LMDR_Guatemala_Batch-4.w1200.jpg', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DAVIDSEN''S X.O. RED LABEL RUM, BLEND 28', 'https://vinenogco.dk/shop/7-spiritus/875-davidsens-xo-red-label-rum-blend-28/', 389.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Davidsens_XO_Red_Label_Blend_28.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('CDI Caraibes Rum', 'https://vinenogco.dk/shop/7-spiritus/1184-cdi-caraibes-rum/', 299.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/CDI_Caraibes_Rum.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Clement Rhum Vieux Agricole 10 ans', 'https://vinenogco.dk/shop/7-spiritus/1185-clement-rhum-vieux-agricole-10-ans/', 699.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Clement-Rhum-Vieux-Agricole-10_aars.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Clement Rhum Vieux Agricole XO', 'https://vinenogco.dk/shop/7-spiritus/1186-clement-rhum-vieux-agricole-xo/', 499.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Clement_Rhum_Vieux_Agricole_XO.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('La Maison Du Rhum Mauritius 2014', 'https://vinenogco.dk/shop/7-spiritus/1314-la-maison-du-rhum-mauritius-2014/', 659.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/LA_maison_Du_Rhum_Mauritius_2014.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('La Maison Du Rhum Guatamala 2011', 'https://vinenogco.dk/shop/7-spiritus/1321-la-maison-du-rhum-guatamala-2011/', 569.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/La_Maison_Du_Rhum_Guatamala_2011-.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Planteray Sealander Rom Gaveæske + 2 glas', 'https://vinenogco.dk/shop/7-spiritus/1361-planteray-sealander-rom-gaveaeske--2-glas/', 299.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/Produktbilleder-Webhop-2-6.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Leth Rhum D'' Haiti Solera 25', 'https://vinenogco.dk/shop/7-spiritus/1526-leth-rhum-d-haiti-solera-25/', 659.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/LETH-Rhum-D-Haiti-Solera-25-Rum.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('LETH Rhum D'' Haiti X.O. Reserve', 'https://vinenogco.dk/shop/7-spiritus/1527-leth-rhum-d-haiti-xo-reserve-/', 649.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/LETH-Rhum-D-Haiti-X.O.-Reserve-Rum.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');
INSERT INTO stg_vinenogco_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('LETH Rhum D'' Haiti X.O. Sauternes Cask', 'https://vinenogco.dk/shop/7-spiritus/1528-leth-rhum-d-haiti-xo-sauternes-cask/', 589.0, TRUE, NULL, NULL, 'https://shop74563.sfstatic.io/upload_dir/shop/_thumbs/LETH-Rhum-D-Haiti-X.O.-Sauternes-Cask.w1200.png', NULL, TIMESTAMPTZ '2026-12-12 12:00:00+00');

SELECT * FROM import_shop('Vinen & Co', 'https://vinenogco.dk', 'stg_vinenogco_dk', 'Rom');

-- Kontrolquery (kør efter import):
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE in_stock) AS paa_lager,
  COUNT(*) FILTER (WHERE NOT in_stock) AS udsolgt,
  COUNT(*) FILTER (WHERE volume_cl IS NULL) AS uden_volumen,
  COUNT(*) FILTER (WHERE abv IS NULL) AS uden_abv,
  MIN(price_dkk) AS min_pris,
  MAX(price_dkk) AS max_pris
FROM stg_vinenogco_dk;
