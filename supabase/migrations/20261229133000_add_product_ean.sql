-- 2026-12-29: products.ean — stregkode (EAN/GTIN) til hard-match på tværs af butikker.
-- Kilde pr. 2026-12: Føtex (active_gtin), Andrup (sku), Bergs (variant.sku).
-- Flere butikker kan følge senere; kolonnen er nullable og forstyrrer intet eksisterende.

ALTER TABLE products ADD COLUMN IF NOT EXISTS ean text;

-- Format-vagt: EAN-8, EAN-13, GTIN-14. Alt andet (inkl. interne shop-SKU'er
-- der ikke er stregkoder) afvises på kolonnen — scrapers skal rense til cifre.
ALTER TABLE products DROP CONSTRAINT IF EXISTS products_ean_format;
ALTER TABLE products ADD CONSTRAINT products_ean_format
    CHECK (ean IS NULL OR ean ~ '^[0-9]{8,14}$');

-- Opslags-index til EAN-match (delvist, kun rækker med værdi).
CREATE INDEX IF NOT EXISTS products_ean_idx ON products (ean) WHERE ean IS NOT NULL;

-- EAN-kolonne på ALLE eksisterende staging-tabeller, så gamle stg_*-tabeller
-- matcher de ny-genererede import-filer (der nu skriver ean via common.py).
DO $$
DECLARE t record;
BEGIN
    FOR t IN SELECT tablename FROM pg_tables
             WHERE schemaname = 'public' AND tablename LIKE 'stg\_%'
    LOOP
        EXECUTE format('ALTER TABLE %I ADD COLUMN IF NOT EXISTS ean text', t.tablename);
    END LOOP;
END $$;
