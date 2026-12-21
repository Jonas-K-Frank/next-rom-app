-- ============================================================
-- FUSIONSRUNDE 11b (2026-12-21): El Dorado 12 års/years-rydning
-- "El Dorado 12 års 70 cl" (el-dorado-12-ars-2, 2 links, 20.12) og det
-- forældreløse "El Dorado 12 år Rom" (el-dorado-12-ar-rom, 0 links, 19.12,
-- Etape 3-import-artefakt uden links) fuseres ind i hovedklyngen
-- "El Dorado 12 years" (el-dorado-12-years, 700/40%, 11 links, 8.11).
-- Gaveæsken (el-dorado-12-y-o-i-gaveaeske-med-1-rom-glas) er SEPARAT (kit-præcedens).
-- Konfliktmodel v2 (runde 11): hvis keeperen allerede har link fra samme butik,
-- flyttes priser (scraped_at-dedupe) og taber-linket slettes.
-- Keeper-regel: volumen > abv > billede > aeldste > flest links.
-- Redirects fanges i romkat_redirects_20261220 FOER sletning.
-- ============================================================
BEGIN;

DO $$
DECLARE
  clusters jsonb := $json$
  [
    ["el-dorado-12-years","el-dorado-12-ars-2","el-dorado-12-ar-rom"]
  ]
  $json$;
  cluster jsonb;
  slug_list text[];
  v_slug text;
  cnt int;
  keeper_id uuid;
  keeper_slug text;
  loser_id uuid;
  loser_link record;
  keeper_link uuid;
  cluster_no int := 0;
BEGIN
  FOR cluster IN SELECT * FROM jsonb_array_elements(clusters) LOOP
    cluster_no := cluster_no + 1;
    SELECT array_agg(s::text) INTO slug_list
    FROM jsonb_array_elements_text(cluster) AS s;

    -- Vagt 1: hver slug i klyngen skal matche praecis 1 produkt
    FOREACH v_slug IN ARRAY slug_list LOOP
      SELECT count(*) INTO cnt FROM products WHERE products.slug = v_slug;
      IF cnt <> 1 THEN
        RAISE EXCEPTION 'R11b VAGT: slug "%" matchede % produkter (forventede 1). AFBRYDER.', v_slug, cnt;
      END IF;
    END LOOP;

    -- Find keeper: volumen > abv > billede > aeldste > flest links
    SELECT p.id, p.slug INTO keeper_id, keeper_slug
    FROM products p
    LEFT JOIN product_retailer_links l ON l.product_id = p.id
    WHERE p.slug = ANY (slug_list)
    GROUP BY p.id, p.slug, p.volume_ml, p.abv, p.image_url, p.created_at
    ORDER BY (p.volume_ml IS NOT NULL) DESC,
             (p.abv IS NOT NULL) DESC,
             (p.image_url IS NOT NULL) DESC,
             p.created_at ASC,
             count(l.id) DESC
    LIMIT 1;

    -- Flyt links fra tabere til keeper + fang redirects + slet tabere
    FOREACH v_slug IN ARRAY slug_list LOOP
      CONTINUE WHEN v_slug = keeper_slug;

      SELECT id INTO loser_id FROM products WHERE products.slug = v_slug;

      INSERT INTO romkat_redirects_20261220 (taber_slug, keeper_slug)
      VALUES (v_slug, keeper_slug)
      ON CONFLICT DO NOTHING;

      -- KONFLIKTMODELLEN: har keeperen allerede et link fra samme butik,
      -- saa flyt priserne (scraped_at-dedupe) og slet taber-linket.
      FOR loser_link IN
        SELECT l.id, l.retailer_id FROM product_retailer_links l WHERE l.product_id = loser_id
      LOOP
        SELECT kl.id INTO keeper_link
        FROM product_retailer_links kl
        WHERE kl.product_id = keeper_id AND kl.retailer_id = loser_link.retailer_id;

        IF keeper_link IS NOT NULL THEN
          INSERT INTO prices (id, link_id, price, in_stock, scraped_at)
          SELECT gen_random_uuid(), keeper_link, p.price, p.in_stock, p.scraped_at
          FROM prices p
          WHERE p.link_id = loser_link.id
            AND NOT EXISTS (
              SELECT 1 FROM prices kp
              WHERE kp.link_id = keeper_link AND kp.scraped_at = p.scraped_at
            );

          DELETE FROM prices WHERE link_id = loser_link.id;
          DELETE FROM product_retailer_links WHERE id = loser_link.id;
          RAISE NOTICE 'R11b: KONFLIKT-butik-link slettet, priser flyttet (taber "%")', v_slug;
        END IF;
      END LOOP;

      -- Resterende (ikke-konfliktende) links flyttes normalt
      UPDATE product_retailer_links
      SET product_id = keeper_id
      WHERE product_id = loser_id;

      DELETE FROM products WHERE id = loser_id;
      RAISE NOTICE 'R11b: taber "%" -> keeper "%"', v_slug, keeper_slug;
    END LOOP;

    RAISE NOTICE 'R11b klynge % faerdig. Keeper: "%"', cluster_no, keeper_slug;
  END LOOP;

  RAISE NOTICE 'R11b: ALLE % KLYNGER FUSIONERET.', cluster_no;
END $$;

COMMIT;

-- Efterkoersel-verifikation:
--   SELECT count(*) FROM products;               -- 3.529 - 2 = 3.527
--   SELECT p.slug, count(l.id) FROM products p
--     LEFT JOIN product_retailer_links l ON l.product_id = p.id
--     WHERE p.slug = 'el-dorado-12-years' GROUP BY p.slug;  -- 13 links (11+2)
