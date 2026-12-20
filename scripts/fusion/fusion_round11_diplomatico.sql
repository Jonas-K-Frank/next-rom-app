-- ============================================================
-- FUSIONSRUNDE 11 v2 (2026-12-20): Diplomatico Reserva Exclusiva-rydning
-- 2 klynger / 6 tabere. V1 fejlede paa 23505: keeperen har allerede
-- et HJ Hansen-link, saa -gb's HJH-link kolliderede paa
-- (product_id, retailer_id). v2 har KONFLIKTMODELLEN med (runde 6-supplement
-- v2-logik): pr. (taber, butik) hvor keeperen allerede har et link:
--   flyt priser til keeper-linket (scraped_at-dedupe) -> slet taber-linket.
-- Derefter flyttes de ikke-konfliktende links normalt.
-- Keeper-regel: volumen > abv > billede > aeldste (created_at) > flest links.
-- Vagt: hver slug skal matche praecis 1 produkt, ellers AFBRYDES HELE scriptet.
-- Klynger angives som JSON (PostgreSQL text[][] kraever rektangulaere dimensioner).
-- Redirects fanges i romkat_redirects_20261220 FOER sletning.
-- ============================================================
BEGIN;

DO $$
DECLARE
  clusters jsonb := $json$
  [
    ["diplomatico-reserva-exclusiva-ron-antiguo-1","diplomatico-reserva-exclusiva-2","diplomatico-reserva-exclusiva-gb","diplomatico-reserva-exclusiva-rum"],
    ["diplomatico-reserva-exclusiva-ron-antiguo","diplomatico-reserva-exclusiva","diplomatico-reserva-exclusiva-fl-35","mini-diplomatico-reserva-exclusiva-rum"]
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
        RAISE EXCEPTION 'R11 VAGT: slug "%" matchede % produkter (forventede 1). AFBRYDER.', v_slug, cnt;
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
          RAISE NOTICE 'R11 klynge %: KONFLIKT-butik-link slettet, priser flyttet (taber "%")', cluster_no, v_slug;
        END IF;
      END LOOP;

      -- Resterende (ikke-konfliktende) links flyttes normalt
      UPDATE product_retailer_links
      SET product_id = keeper_id
      WHERE product_id = loser_id;

      DELETE FROM products WHERE id = loser_id;
      RAISE NOTICE 'R11 klynge %: taber "%" -> keeper "%"', cluster_no, v_slug, keeper_slug;
    END LOOP;

    RAISE NOTICE 'R11 klynge % faerdig. Keeper: "%"', cluster_no, keeper_slug;
  END LOOP;

  RAISE NOTICE 'R11: ALLE % KLYNGER FUSIONERET.', cluster_no;
END $$;

-- ============================================================
-- LG Whisky fejlpris-rettelse: scraperen fandt 636 kr. 2026-12-12;
-- Jonas har verifieret LG's PDP: 35 cl / 40% / 199 kr. (CleanShot 20-12-2026).
-- Linket ligger nu i 35 cl-klyngens keeper; vi indsætter en korrigeret,
-- aktuel pris-raekke, saa PDP'en viser 199 kr. med det samme.
-- Januar-scrapen (ca. 5. jan) bekaefter/overskriver automatisk.
-- ============================================================
INSERT INTO prices (id, link_id, price, in_stock, scraped_at)
SELECT gen_random_uuid(), l.id, 199.00, true, now()
FROM product_retailer_links l
JOIN products p ON p.id = l.product_id
JOIN retailers r ON r.id = l.retailer_id
WHERE p.slug = 'diplomatico-reserva-exclusiva-ron-antiguo'
  AND r.name = 'LG Whisky';

COMMIT;

-- Efterkoersel-verifikation (koer hver for sig):
--   SELECT count(*) FROM products;              -- 3.529
--   SELECT count(*) FROM product_retailer_links; -- 4.520 (minus evt. slettede konflikt-links)
--   SELECT count(*) FROM romkat_redirects_20261220;
--   SELECT p.slug, r.name, pr.price, pr.in_stock, pr.scraped_at::date
--   FROM products p
--   JOIN product_retailer_links l ON l.product_id = p.id
--   JOIN retailers r ON r.id = l.retailer_id
--   LEFT JOIN prices pr ON pr.link_id = l.id
--   WHERE p.slug = 'diplomatico-reserva-exclusiva-ron-antiguo'
--     AND r.name = 'LG Whisky'
--   ORDER BY pr.scraped_at DESC;   -- nyeste = 199.00 / true
