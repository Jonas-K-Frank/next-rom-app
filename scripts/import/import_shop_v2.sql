-- import_shop v2.1 (2026-12-29): EAN-understøttelse.
-- NU: staging-rækker kan have ean (Føtex GTIN, Andrup/Bergs sku). Nye produkter
-- får ean med, og eksisterende produkter får NULL-backfill (COALESCE — en
-- eksisterende EAN overskrives ALDRIG). Kræver ean-kolonne på staging-tabellen
-- (migration 20261229133000 tilføjer den på alle stg_%-tabeller).
--
-- import_shop v2 (2026-12-05): håndterer URL-skift pr. (produkt, butik).
--
-- ÆNDRING vs. v1: Nyt trin 3a opdaterer et EKSISTERENDE links product_url,
-- når samme produkt+butik nu findes på en ny URL (fx Juuls "-1"-suffikser).
-- v1 forsøgte at indsætte et nyt link -> duplicate key på
-- (product_id, retailer_id). Pris-historikken hænger stadig fast på det
-- samme link-id — historik bevares.
--
-- Koerselsrækkefølge (månedlig runde, pr. butik):
--   1) Kør den friske import-SQL-fil (TRUNCATE + INSERTs af staging)
--   2) Kør HELE denne fil (CREATE OR REPLACE FUNCTION)
--   3) SELECT * FROM import_shop('Butik', 'https://...', 'stg_butik_dk', 'Rom');

-- Originalen har parameter-defaults, som CREATE OR REPLACE ikke må fjerne
-- (ERROR 42P13) — derfor DROP først. Funktionsteksten genskabes fuldstændigt
-- herfra; intet går tabt (data bor i tabellerne, ikke i funktionen).
DROP FUNCTION IF EXISTS import_shop(text, text, text, text);

CREATE FUNCTION import_shop(
    p_shop_name text,
    p_base_url  text,
    p_staging   text,
    p_category  text DEFAULT 'Rom'
)
RETURNS TABLE(produkter bigint, links bigint, priser bigint)
LANGUAGE plpgsql
AS $$
BEGIN
    -- 1) Butikken
    INSERT INTO retailers (id, name, base_url, created_at)
    VALUES (gen_random_uuid(), p_shop_name, p_base_url, now())
    ON CONFLICT (base_url) DO UPDATE SET name = EXCLUDED.name;

    -- 2) Produkterne (dedup + dekodning, som whisky.dk-versionen)
    EXECUTE format('
        WITH dedup AS (
            SELECT DISTINCT ON (normalize_name(s.name), COALESCE(s.volume_cl * 10, 0)) s.*
            FROM %I s
            WHERE s.name IS NOT NULL
            ORDER BY normalize_name(s.name), COALESCE(s.volume_cl * 10, 0), s.url
        )
        INSERT INTO products (id, name, volume_ml, abv, category, created_at, image_url, normalized_name, ean)
        SELECT gen_random_uuid(), decode_entities(d.name), COALESCE(d.volume_cl * 10, 0),
               d.abv, %L, now(), d.image_url, normalize_name(d.name), d.ean
        FROM dedup d
        ON CONFLICT (normalized_name, volume_ml) DO UPDATE
            SET name      = decode_entities(EXCLUDED.name),
                abv       = COALESCE(EXCLUDED.abv, products.abv),
                image_url = COALESCE(EXCLUDED.image_url, products.image_url),
                ean       = COALESCE(products.ean, EXCLUDED.ean)
    ', p_staging, p_category);

    -- 3a) NY: URL-skift pr. (produkt, butik) -> opdatér det eksisterende link
    --     i stedet for at indsætte et konkurrerende (unique product_id, retailer_id).
    EXECUTE format('
        WITH dedup AS (
            SELECT DISTINCT ON (normalize_name(s.name), COALESCE(s.volume_cl * 10, 0)) s.*
            FROM %I s
            WHERE s.name IS NOT NULL
            ORDER BY normalize_name(s.name), COALESCE(s.volume_cl * 10, 0), s.url
        )
        UPDATE product_retailer_links l
        SET product_url = d.url,
            description = COALESCE(decode_entities(d.description), l.description)
        FROM dedup d
        JOIN products p
             ON p.normalized_name = normalize_name(d.name)
            AND p.volume_ml = COALESCE(d.volume_cl * 10, 0)
        JOIN retailers r ON r.base_url = %L
        WHERE l.product_id = p.id
          AND l.retailer_id = r.id
          AND l.product_url <> d.url
          -- Sikkerhed: opdatér KUN hvis mål-URLen ikke allerede bruges af et
          -- andet link (links_product_url_key er globalt unik). Hvis URLen er
          -- optaget af et andet produkts link, er det et fusions-spørgsmål
          -- (Jonas godkender manuelt) — importen springer over og fortsætter.
          AND NOT EXISTS (
              SELECT 1 FROM product_retailer_links o
              WHERE o.product_url = d.url
                AND o.id <> l.id
          )
    ', p_staging, p_base_url);

    -- 3) Linkene (nu kun produkter uden eksisterende link i butikken)
    EXECUTE format('
        WITH dedup AS (
            SELECT DISTINCT ON (normalize_name(s.name), COALESCE(s.volume_cl * 10, 0)) s.*
            FROM %I s
            WHERE s.name IS NOT NULL
            ORDER BY normalize_name(s.name), COALESCE(s.volume_cl * 10, 0), s.url
        )
        INSERT INTO product_retailer_links (id, product_id, retailer_id, product_url, external_id, description, created_at)
        SELECT gen_random_uuid(), p.id, r.id, d.url,
               substring(d.url from ''(\d+)''),
               decode_entities(d.description), now()
        FROM dedup d
        JOIN products p
             ON p.normalized_name = normalize_name(d.name)
            AND p.volume_ml = COALESCE(d.volume_cl * 10, 0)
        JOIN retailers r ON r.base_url = %L
        WHERE NOT EXISTS (
            SELECT 1 FROM product_retailer_links l
            WHERE l.product_id = p.id
              AND l.retailer_id = r.id
        )
        ON CONFLICT (product_url) DO UPDATE
            SET description = decode_entities(EXCLUDED.description)
    ', p_staging, p_base_url);

    -- 4) Priserne (historik: ny række pr. (link, scraped_at))
    EXECUTE format('
        WITH dedup AS (
            SELECT DISTINCT ON (normalize_name(s.name), COALESCE(s.volume_cl * 10, 0)) s.*
            FROM %I s
            WHERE s.name IS NOT NULL
            ORDER BY normalize_name(s.name), COALESCE(s.volume_cl * 10, 0), s.url
        )
        INSERT INTO prices (id, link_id, price, in_stock, scraped_at)
        SELECT gen_random_uuid(), l.id, d.price_dkk, d.in_stock, d.scraped_at
        FROM dedup d
        JOIN product_retailer_links l ON l.product_url = d.url
        WHERE d.price_dkk IS NOT NULL
          AND NOT EXISTS (
              SELECT 1 FROM prices pr
              WHERE pr.link_id = l.id
                AND pr.scraped_at = d.scraped_at
          )
    ', p_staging);

    RETURN QUERY SELECT
        (SELECT count(*) FROM products),
        (SELECT count(*) FROM product_retailer_links),
        (SELECT count(*) FROM prices);
END;
$$;
