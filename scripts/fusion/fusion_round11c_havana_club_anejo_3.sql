-- ============================================================
-- FUSIONSRUNDE 11c (2026-12-21): Havana Club Añejo 3 Años (v3-audit-bonus)
-- "Havana Club Anejo 3 Anos" (havana-club-anejo-3-anos) og
-- "Havana Club Anejo 3 Yo Rum" (anejo-3-yo-rum) — begge 700 ml/37,5%,
-- fundet af v3-audit-queryen (eneste kollision i kataloget). Samme flaske.
-- NB: Runde 6's tilbageholdte Kj&S "Anejo 3"-række (ABV-uvis, 37,5 vs 40)
-- er en ANDEN sag og røres IKKE her — den har ikke 40% og er ikke på listen.
-- Konfliktmodel v2, keeper-regel: volumen > abv > billede > aeldste > flest links.
-- Redirects fanges i romkat_redirects_20261220 FOER sletning.
-- ============================================================
BEGIN;

DO $$
DECLARE
  clusters jsonb := $json$
  [
    ["havana-club-anejo-3-anos","anejo-3-yo-rum"]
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
        RAISE EXCEPTION 'R11c VAGT: slug "%" matchede % produkter (forventede 1). AFBRYDER.', v_slug, cnt;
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
          RAISE NOTICE 'R11c: KONFLIKT-butik-link slettet, priser flyttet (taber "%")', v_slug;
        END IF;
      END LOOP;

      UPDATE product_retailer_links
      SET product_id = keeper_id
      WHERE product_id = loser_id;

      DELETE FROM products WHERE id = loser_id;
      RAISE NOTICE 'R11c: taber "%" -> keeper "%"', v_slug, keeper_slug;
    END LOOP;

    RAISE NOTICE 'R11c klynge % faerdig. Keeper: "%"', cluster_no, keeper_slug;
  END LOOP;

  RAISE NOTICE 'R11c: ALLE % KLYNGER FUSIONERET.', cluster_no;
END $$;

COMMIT;

-- Efterkoersel: hent redirect-paret (til next.config.ts) + kontrol:
--   SELECT * FROM romkat_redirects_20261220 WHERE taber_slug IN ('havana-club-anejo-3-anos','anejo-3-yo-rum');
--   SELECT count(*) FROM products;   -- 3.527 - 1 = 3.526
