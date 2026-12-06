-- Whisky.dk import (staging) - 653 rom
-- Genereret af scripts/scrape/ - scraped_at 2026-12-05
-- Koer: 1) hele denne fil, 2) SELECT * FROM import_shop('Whisky.dk', 'https://www.whisky.dk', 'stg_whisky_dk', 'Rom');
-- Volumen/ABV fra produktsidens h1 (ikke thumbnail). Uden volumen: 183, uden ABV: 15.

CREATE TABLE IF NOT EXISTS stg_whisky_dk (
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
TRUNCATE stg_whisky_dk;
ALTER TABLE stg_whisky_dk ENABLE ROW LEVEL SECURITY;

