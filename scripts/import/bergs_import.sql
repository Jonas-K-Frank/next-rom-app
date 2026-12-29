-- Bergs Vinimport import (staging) - 0 rom
-- Genereret af scripts/scrape/ - scraped_at 2026-12-29
-- Koer: 1) hele denne fil, 2) SELECT * FROM import_shop('Bergs Vinimport', 'https://bergs-vinimport.dk', 'stg_bergs_dk', 'Rom');
-- Shopify products.json (kun 'rom'-kollektionen verificeret 2026-12-19). Billeder: cdn.shopify.com (allerede i remotePatterns). in_stock fra variants[0].available (bool, aldrig NULL). variant.grams er emballagevægt — bruges ALDRIG som volumen. variant.sku = EAN gemt i staging (renset via to_ean). compare_at_price ignoreres (stregpris).

CREATE TABLE IF NOT EXISTS stg_bergs_dk (
    name TEXT,
    url TEXT,
    price_dkk NUMERIC,
    in_stock BOOLEAN NOT NULL,
    volume_cl NUMERIC,
    abv NUMERIC,
    image_url TEXT,
    description TEXT,
    ean TEXT,
    scraped_at TIMESTAMPTZ NOT NULL
);
ALTER TABLE stg_bergs_dk ADD COLUMN IF NOT EXISTS ean TEXT;

-- Standard: tøm staging før hver gen-import, så gamle rækker aldrig blandes med nye.
TRUNCATE stg_bergs_dk;
ALTER TABLE stg_bergs_dk ENABLE ROW LEVEL SECURITY;


SELECT * FROM import_shop('Bergs Vinimport', 'https://bergs-vinimport.dk', 'stg_bergs_dk', 'Rom');

-- Kontrolquery (kør efter import):
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE in_stock) AS paa_lager,
  COUNT(*) FILTER (WHERE NOT in_stock) AS udsolgt,
  COUNT(*) FILTER (WHERE volume_cl IS NULL) AS uden_volumen,
  COUNT(*) FILTER (WHERE abv IS NULL) AS uden_abv,
  COUNT(*) FILTER (WHERE ean IS NOT NULL) AS med_ean,
  MIN(price_dkk) AS min_pris,
  MAX(price_dkk) AS max_pris
FROM stg_bergs_dk;
