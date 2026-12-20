-- ============================================================
-- FUSIONSRUNDE 10 (2026-12-20): Havnens Vin-kandidatrunde
-- 31 klynger / 44 tabere (trgm-sweep sim > 0,35 + volumen/ABV-slækning,
-- manuel gennemgang + PDP-verifikation af tvivlscases).
-- Keeper-regel: volumen > abv > billede > aeldste (created_at).
-- Vagt: hver slug skal matche præcis 1 produkt, ellers AFBRYDES HELE scriptet.
-- Klynger angives som JSON (PostgreSQL-text[][] kraever rektangulaere dimensioner).
-- Redirects fanges i romkat_redirects_20261220 FOER sletning.
-- IKKE med (PDP-tjek koen): ron-quorhum-encanto-fl-70-2 (Barlife FL 70),
--   a-h-riise-non-plus-ultra-very-rare-old-edition, a-h-riise-signature,
--   a-h-riise-signature-batch-1, puntacana-xox, ron-quorhum-antilia-artisanal-rum.
-- ============================================================
BEGIN;

DO $$
DECLARE
  clusters jsonb := $json$
  [
    ["autentico-nativo-15-y-o-romflaske-fra-panama-med-15-ars-lagring-autentico-nativo-15-y-o-modnet-panamansk-rom-med-vanilje-og-torret-frugt-autentico-nativo-15-ar-gammel-rom-panama-mork-flaske-med-elegant-label","autentico-nativo-rum-15-ars"],
    ["autentico-nativo-xo-panama-elegant-mork-romflaske-panama-rom-autentico-nativo-xo-lagret-i-cognacfadsfade-autentico-nativo-xo-premium-panamansk-rom-med-gylden-ravfarve","autentico-nativo-rum-xo"],
    ["autentico-nativo-overproof-panama","autentico-nativo-overproof-rum"],
    ["don-q-151-proof","don-q-151-overproof-puerto-rico-rom","don-q-151-overproof-rom"],
    ["don-q-double-wood-port-cask-finish","don-q-double-cask-port-finish-rom"],
    ["english-harbour-5-y-o-madeira-cask-finish","english-harbour-madeira-cask-finish-rom"],
    ["espero-caribbean-coconut-rum-40-procent-gaveaeske-med-to-glas","a-michler-ron-espero-coconut-rum-gavesaet-med-2-glas-romlikor"],
    ["navy-island-navy-strength-jamaica","navy-island-jamaica-navy-str","navy-island-navy-strength-rom"],
    ["old-st-croix-royal-danish-navy-strength-sukkerrorsbaseret-spiritus","old-st-croix-royal-danish-navy-strength"],
    ["old-st-croix-elixir-orange-grove","old-st-croix-elixir-orange-grove-fl-70-2","old-st-croix-elixir-orange-grove-2"],
    ["oliver-s-exquisito-1990","oliver-s-exquisito-soleras-1990-rom","exquisito-1990-oliver-ron-de-santo-domingo-dominikanske-republik-rom"],
    ["opthimus-magna-cum-laude-21","opthimus-21-magna-cum-laude-rom"],
    ["opthimus-master-selection-12","opthimus-rum-12-master-selection","opthimus-12-master-selection-rom"],
    ["opthimus-summa-cum-laude-25","opthimus-25-summa-cum-laude-rom"],
    ["quorhum-encanto-13-yo-artisanal-rum-flaske-med-rom","quorhum-encanto-13-artisanal-rum-2","ron-quorhum-encanto"],
    ["quorhum-port-cask-limited-edition-rom","quorhum-port-cask-limited-edition-rum"],
    ["quorhum-terra-nova-16-years-artisanal-rum-flaske-med-rom","quorhum-terra-nova-16-artisanal-rum-2"],
    ["ron-espero-caribbean-banana-rum","a-michler-ron-espero-caribbean-banana-rum","espero-caribbean-banana-rum-liquer"],
    ["ron-espero-coconut-rum","a-michler-ron-espero-coconut-rum-romlikor","espero-caribbean-coconut"],
    ["eksklusiv-flaske-af-ron-santiago-de-cuba-20-years-old-extra-anejo-rom-i-elegant-gaveaeske","ron-santiago-de-cuba-20-y-o-extra-anejo","ron-santiago-de-cuba-20-ars-extra-anejo-gran-reserva-cuba","santiago-de-cuba-20-ars-rom"],
    ["ron-sostenible-triple-cask-8-y-o","ron-sostenible-8-ar-triple-cask-rom","ron-sostenible-8-ar-triple-cask-the-conscious-choice-dominikanske-republik-rom"],
    ["rum-nation-venezuela-xo-25th-anniversary","venezuela-xo-25th-anniversary-rum-nation"],
    ["stroh-80-original-inlander-rum-1-liters-flaske-med-den-ikoniske-buede-form-og-orange-etiket-fra-havnens-vin","stroh-original"],
    ["ostrigsk-inlander-rum-med-karamel-krydderier-og-toastet-sukker-perfekt-til-cocktails-og-varme-drikke","stroh-80-2"],
    ["stroh-jagertee-2","stroh-jagertee"],
    ["takamaka-rum-blanc-lys-romflaske-med-eksotisk-etiket-fra-seychellerne-hos-havnens-vin","takamaka-blanc-rum","takamaka-blanc-seychellerne-hvid-rom"],
    ["terra-verde-cask-strength-x-o","terra-verde-xo-cask-strength"],
    ["worthy-park-special-cask-finish-calvados-10-y-o-mork-jamaicansk-romflaske-worthy-park-calvados-finish-10-ar-pot-still-rom-med-aeble-og-traenoter-worthy-park-jamaica-calvados-finish-limited-edition-10-ar-gammel-romflaske","worthy-park-special-cask-series-calvados-rom","worthy-park-rom-calvados-finish-limited-edt"],
    ["alt-tekst-alternativ-tekst-monsters-of-rum-jamaica-mork-og-intens-jamaicansk-romflaske-jamaica-rum-monsters-of-rum-kraftfuld-stil-fra-caribien-monsters-of-rum-jamaica-hojester-rom-med-tropisk-frugtkarakter","monsters-of-rum-anansi-jamaicansk-rom"],
    ["monsters-of-rum-colombia","monsters-of-rum-caiman-colombiansk-rom"],
    ["puntacana-tesoro","oliver-oliver-puntacana-tesoro-xo"]
  ]
  $json$;
  cluster jsonb;
  slug_list text[];
  v_slug text;
  cnt int;
  keeper_id uuid;
  keeper_slug text;
  loser_id uuid;
  cluster_no int := 0;
BEGIN
  FOR cluster IN SELECT * FROM jsonb_array_elements(clusters) LOOP
    cluster_no := cluster_no + 1;
    SELECT array_agg(s::text) INTO slug_list
    FROM jsonb_array_elements_text(cluster) AS s;

    -- Vagt 1: hver slug i klyngen skal matche præcis 1 produkt
    FOREACH v_slug IN ARRAY slug_list LOOP
      SELECT count(*) INTO cnt FROM products WHERE products.slug = v_slug;
      IF cnt <> 1 THEN
        RAISE EXCEPTION 'R10 VAGT: slug "%" matchede % produkter (forventede 1). AFBRYDER.', v_slug, cnt;
      END IF;
    END LOOP;

    -- Find keeper: volumen > abv > billede > aeldste
    SELECT p.id, p.slug INTO keeper_id, keeper_slug
    FROM products p
    WHERE p.slug = ANY (slug_list)
    ORDER BY (p.volume_ml IS NOT NULL) DESC,
             (p.abv IS NOT NULL) DESC,
             (p.image_url IS NOT NULL) DESC,
             p.created_at ASC
    LIMIT 1;

    -- Flyt links fra tabere til keeper + fang redirects + slet tabere
    FOREACH v_slug IN ARRAY slug_list LOOP
      CONTINUE WHEN v_slug = keeper_slug;

      SELECT id INTO loser_id FROM products WHERE products.slug = v_slug;

      INSERT INTO romkat_redirects_20261220 (taber_slug, keeper_slug)
      VALUES (v_slug, keeper_slug)
      ON CONFLICT DO NOTHING;

      UPDATE product_retailer_links
      SET product_id = keeper_id
      WHERE product_id = loser_id;

      DELETE FROM products WHERE id = loser_id;
      RAISE NOTICE 'R10 klynge %: taber "%" -> keeper "%"', cluster_no, v_slug, keeper_slug;
    END LOOP;

    RAISE NOTICE 'R10 klynge % færdig. Keeper: "%"', cluster_no, keeper_slug;
  END LOOP;

  RAISE NOTICE 'R10: ALLE % KLYNGER FUSIONERET.', cluster_no;
END $$;

COMMIT;

-- Efterkoersel-verifikation:
-- Forventet samlet: 31 klynger, 44 tabere (19 klynger a 1 taber, 11 a 2 tabere, Santiago-klyngen a 3).
