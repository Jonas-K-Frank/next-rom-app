
SELECT * FROM import_shop('Whisky.dk', 'https://www.whisky.dk', 'stg_whisky_dk', 'Rom');

-- Kontrolquery (kør efter import):
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE in_stock) AS paa_lager,
  COUNT(*) FILTER (WHERE NOT in_stock) AS udsolgt,
  COUNT(*) FILTER (WHERE volume_cl IS NULL) AS uden_volumen,
  COUNT(*) FILTER (WHERE abv IS NULL) AS uden_abv,
  MIN(price_dkk) AS min_pris,
  MAX(price_dkk) AS max_pris
FROM stg_whisky_dk;
