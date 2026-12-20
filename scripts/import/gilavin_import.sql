-- Gila Vin import (staging) - 21 rom
-- Genereret af scripts/scrape/ - scraped_at 2026-12-19
-- Koer: 1) hele denne fil, 2) SELECT * FROM import_shop('Gila Vin', 'https://gilavin.dk', 'stg_gilavin_dk', 'Rom');
-- WooCommerce/Elementor. Lagerstatus fra li-klasse (instock/outofstock). Billeder: gilavin.dk/wp-content (NYT domæne — tilføj remotePatterns ved deploy). Beskrivelser fra PDP JSON-LD/og:description (tynde — pipeline-kilder, ikke færdigtekster). 'Danmark'-underkategorien er en delmængde og scrapes ikke.

CREATE TABLE IF NOT EXISTS stg_gilavin_dk (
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
TRUNCATE stg_gilavin_dk;
ALTER TABLE stg_gilavin_dk ENABLE ROW LEVEL SECURITY;

INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A. H. Riise X.O Reserve Port Cask', 'https://gilavin.dk/vare/a-h-riise-x-o-reserve-port-cask/', 565.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.-H.-Riise-X.O-Reserve-Port-Cask-300x600.jpg', 'A.H. Riise Rom.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A.H. Riise Black Barrel Premium Navy Spiced', 'https://gilavin.dk/vare/a-h-riise-black-barrel-premium-navy-spiced/', 330.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.H.-Riise-Black-Barrel-Premium-Navy-Spiced.png', 'A.H. Riise Rom.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A.H. Riise Kong Haakon XO Royal Reserve', 'https://gilavin.dk/vare/a-h-riise-kong-haakon-xo-royal-reserve/', 440.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.H.-Riise-Kong-Haakon-XO-Royal-Reserve.png', 'Dansk rom', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A.H. Riise Non Puls Ultra Black Edition', 'https://gilavin.dk/vare/a-h-riise-non-puls-ultra-black-edition/', 745.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.-H.-Riise-Non-Plus-Ultra-Black-Edition-1.png', 'Dansk rom', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A.H. Riise Royal Danish Navy Saint Thomas', 'https://gilavin.dk/vare/a-h-riise-royal-danish-navy-saint-thomas/', 450.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.H.-Riise-Royal-Danish-Navy-Saint-Thomas.png', 'Dansk rom', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('A.H. Riise The Frigate Jylland', 'https://gilavin.dk/vare/a-h-riise-the-frigate-jylland/', 470.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/A.H.-Riise-The-Frigate-Jylland.png', 'A.H. Riise Rom.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Abuelo 7 år Anejo Reserva Superior Panama', 'https://gilavin.dk/vare/abuelo-7-aar-anejo-reserva-superior-panama/', 325.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2024/12/Abuelo-7-aar-Anejo-Reserva-Superior-Panama-300x887.png', 'Skøn rom fra Panama.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DGR 1', 'https://gilavin.dk/vare/dgr-1/', 325.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2023/10/Den-Gode-Rom-1-300x675.png', 'Dansk romblanderi, vores helt eget blend.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DGR 2', 'https://gilavin.dk/vare/dgr-2/', 325.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2023/10/Den-Gode-Rom-2-300x688.png', 'Dansk romblanderi, vores helt eget blend.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('DGR 3', 'https://gilavin.dk/vare/dgr-3/', 325.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2023/10/Den-Gode-Rom-3-1-300x680.png', 'Dansk romblanderi, vores helt eget blend.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('MEZ Clado Dark C', 'https://gilavin.dk/vare/mez-clado-dark-c/', 375.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2022/08/Mezclado-Dark-C.jpg', 'Dansk romlikør.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('MEZ Clado Drivkraft', 'https://gilavin.dk/vare/mez-clado-drivkraft/', 525.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2026/05/MEZ-Clado-Drivkraft-300x530.png', 'Luksus på flaske :-)', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('MEZ Clado Forårs Edition 50 cl', 'https://gilavin.dk/vare/mez-clado-foraars-edition-50-cl/', 300.0, TRUE, 50.0, NULL, 'https://gilavin.dk/wp-content/uploads/2023/02/MEZ-Clado-Foraars-Edition.png', 'Dansk romlikør.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('MEZ Clado Jule Edition', 'https://gilavin.dk/vare/mez-clado-jule-edition/', 325.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2024/11/Julerom-2023-300x683.png', 'Fantastisk julerom', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('MEZ Clado Prestige', 'https://gilavin.dk/vare/mez-clado-prestige/', 500.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2024/05/MEZ-Clado-Prestige-300x526.png', 'Luksus på flaske :-)', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Mezan Rum Jamaican Ex-Bourbon XO', 'https://gilavin.dk/vare/mezan-rum-jamaican-ex-bourbon-xo/', 359.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2024/12/Mezan-Rum-Jamaican-Ex-Bourbon-XO-300x754.png', 'Skøn rom fra Jamaica.', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Old St. Croix Elixir Orange Grove', 'https://gilavin.dk/vare/old-st-croix-elixir-orange-grove/', 355.0, FALSE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2026/05/Old-St.-Croix-Elixir-Orange-Grove-300x619.png', 'Lækker rom fra Old Saint Croix', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Old St. Croix XO Reserva Legacy', 'https://gilavin.dk/vare/old-st-croix-xo-reserva-legacy/', 415.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2026/05/Old-St.-Croix-XO-Reserva-Legacy-300x578.png', 'Caribisk spiritus', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Old St. Croix XO Reserve 175 Anniversary (A.H. Riise)', 'https://gilavin.dk/vare/old-st-croix-xo-reserve-175-anniversary-a-h-riise/', 569.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2021/08/Old-St.-Croix-XO-Reserve-175-Anniversary-300x565.png', 'Dansk rom', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Old St. Croix XO Reserve Ambre D’Or', 'https://gilavin.dk/vare/old-st-croix-xo-reserve-ambre-dor/', 515.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2026/05/Old-St.-Croix-XO-Reserve-Ambre-DOr-300x562.png', 'Caribisk spiritus', TIMESTAMPTZ '2026-12-19 12:00:00+00');
INSERT INTO stg_gilavin_dk (name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, scraped_at) VALUES ('Old St. Croix XO Reserve Superior Cask', 'https://gilavin.dk/vare/old-st-croix-xo-reserve-superior-cask/', 475.0, TRUE, NULL, NULL, 'https://gilavin.dk/wp-content/uploads/2026/01/Old-St.-Croix-XO-Reserve-Superior-Cask-300x576.png', 'Dansk rom', TIMESTAMPTZ '2026-12-19 12:00:00+00');

SELECT * FROM import_shop('Gila Vin', 'https://gilavin.dk', 'stg_gilavin_dk', 'Rom');

-- Kontrolquery (kør efter import):
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE in_stock) AS paa_lager,
  COUNT(*) FILTER (WHERE NOT in_stock) AS udsolgt,
  COUNT(*) FILTER (WHERE volume_cl IS NULL) AS uden_volumen,
  COUNT(*) FILTER (WHERE abv IS NULL) AS uden_abv,
  MIN(price_dkk) AS min_pris,
  MAX(price_dkk) AS max_pris
FROM stg_gilavin_dk;
