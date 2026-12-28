-- ============================================================
-- LAG 2 (2026-12-28): fusion_rules — manuelle fusionsbeslutninger
-- bliver varige regler.
--
-- idé: hver gang en fusionsrunde godkender (eller afviser) et par,
-- gemmes reglen: loser_key = romkat_rule_key(taberens navn) og
-- winner_key = romkat_rule_key(keeperens navn). Fremtidige import-
-- runder, der genplanter samme navnevariant, fanges AUTOMATISK af
-- scripts/fusion/fusion_auto_v2.sql (regel-trinnet) — uden ny
-- manuel gennemgang.
--
-- genplant-mønstret (Santiago/Abuelo/El Dorado 12/Havana Club 3...)
-- rammer ca. én gang pr. importrunde: en butik skriver samme flaske
-- med en ny navneform, som hverken v2-nøglen eller trgm-tærsklen
-- fanger. Reglen fanger den.
--
-- afvisninger gemmes som action='block'-regler: parret rapporteres
-- aldrig igen som kandidat (Jonas' kendte afvisninger: Stroh 60 vs
-- 80, lande-ord-par, fadfinish-kryds, batch-varianter osv.).
--
-- RÆKKEFØLGE: kør denne migration FØR scripts/fusion/
-- fusion_rules_seed_20261228.sql (seed fra redirect-journalerne).
-- ============================================================

-- Sikkerhedsnet (romkat_slugify afhænger af den samme extension)
CREATE EXTENSION IF NOT EXISTS unaccent;

-- ------------------------------------------------------------
-- 1) fusion_rules-tabellen
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS fusion_rules (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  loser_key   text NOT NULL,   -- romkat_rule_key på taberens navn
  winner_key  text NOT NULL,   -- romkat_rule_key på keeperens navn
  winner_slug text,            -- ØJEBLIKSBILLEDE af keeperens slug (info only —
                               -- keeper kan selv blive fusioneret væk senere)
  action      text NOT NULL DEFAULT 'fuse' CHECK (action IN ('fuse', 'block')),
  rule_source text NOT NULL,   -- 'seed: redirects runde 5-11', 'runde 12', 'Jonas 2027-01-05' ...
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fusion_rules_unique UNIQUE (loser_key, winner_key, action)
);

CREATE INDEX IF NOT EXISTS fusion_rules_loser_key_idx ON fusion_rules (loser_key);

COMMENT ON TABLE fusion_rules IS
  'Varige fusionsregler: navnevariant (loser_key) fuses til eller blokeres mod winner_key. Fyldes af fusions-scripts (romkat_capture_fusion_rule) og af seed-scriptet 20261228.';

-- ------------------------------------------------------------
-- 2) romkat_rule_key(tekst) — den kanoniske regel-nøgle
--
-- = normalize_name_v2 v3-logik + unaccent + bindestreg-håndtering,
-- så ÉN funktion kan danne nøglen ud fra BÅDE et produkt-navn og
-- en slug fra redirect-journalerne (slugify taberefterstillede
-- volumen/ABV og accenter, men bevarer rom/rum/år-ord — dem rydder
-- denne funktion, og så er de to stier ens).
--
-- Faldgrube (v2/v3-arv): PostgreSQL-regex bruger \y som word
-- boundary, IKKE \b. Geninstallér ALDRIG uden år-ords-leddene
-- (v3, 2026-12-21).
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION romkat_rule_key(raw text) RETURNS text
LANGUAGE sql STABLE AS $$
SELECT btrim(regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
       regexp_replace(
         lower(coalesce(unaccent(coalesce(decode_entities(raw), raw)), '')),
         '-', ' ', 'g'),                                        -- slug-strenger: "havana-club" → "havana club"
         '''', '', 'g'),                                         -- apostroffer
         '[0-9]+([.,][0-9]+)?\s*%\s*(vol)?', '', 'g'),           -- "40%", "41,2% vol"
         '\y\d+([.,][0-9]+)?\s*(cl|ml|l|liter)\y', '', 'g'),     -- "70 cl", "1 liter"
         '\y(years?|års?|aars?|ars?|años?|anos?)\y', '', 'g'),        -- år-ord (v3 + 'ar': unaccent kører FØRST her, så 'år'→'ar')
         '\y(y\.o|yo|y o)\y', '', 'g'),                          -- Y.O.-stavinger (v3)
         '\y(rom|rum|rhum)\y', '', 'g'),                         -- rom/rum/rhum som ord
         '[[:punct:]]', ' ', 'g'),
       '\s+', ' ', 'g'));
$$;

-- ------------------------------------------------------------
-- 3) romkat_capture_fusion_rule — kaldes fra ALLE fusions-scripts
--
-- Kaldes INDEN taber-rækkerne slettes (navnene skal stadig findes).
-- Eksempel (i fusion-scriptets transaktion):
--   SELECT romkat_capture_fusion_rule('0e7fb65d-…', 'b7983c5d-…', 'runde 12');
-- Ved array-tabere:
--   SELECT romkat_capture_fusion_rule(l, '<keeper-uuid>', 'runde 12')
--   FROM unnest(ARRAY['…','…']::uuid[]) l;
--
-- VAGT: hvis taber eller keeper ikke findes i products, AFBRYDES
-- kaldet med fejl (stille no-op = fangst der ligner succes = det
-- værste udfald; taberen kan være slettet af et tidligere trin i
-- samme transaktion — kald fangsten FØR sletning).
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION romkat_capture_fusion_rule(
  p_loser_id  uuid,
  p_winner_id uuid,
  p_source    text
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v_loser_key text;
  v_winner_key text;
  v_winner_slug text;
BEGIN
  IF p_loser_id IS NULL OR p_winner_id IS NULL OR p_loser_id = p_winner_id THEN
    RETURN;
  END IF;

  SELECT romkat_rule_key(l.name), romkat_rule_key(w.name), w.slug
    INTO v_loser_key, v_winner_key, v_winner_slug
  FROM products l, products w
  WHERE l.id = p_loser_id AND w.id = p_winner_id;

  IF v_loser_key IS NULL OR v_winner_key IS NULL THEN
    RAISE EXCEPTION 'romkat_capture_fusion_rule: taber (%) eller keeper (%) findes ikke i products — kald fangsten FØR sletning af tabere', p_loser_id, p_winner_id;
  END IF;

  INSERT INTO fusion_rules (loser_key, winner_key, winner_slug, action, rule_source)
  VALUES (v_loser_key, v_winner_key, v_winner_slug, 'fuse', p_source)
  ON CONFLICT (loser_key, winner_key, action) DO NOTHING;
END $$;

-- ------------------------------------------------------------
-- 4) romkat_capture_block_rule — afvisninger (kaldes med begge
-- produkters id, så længe begge findes; parret undertrykkes i
-- fremtidige kandidatrapporter)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION romkat_capture_block_rule(
  p_a_id uuid,
  p_b_id uuid,
  p_source text
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v_a_key text; v_b_key text;
BEGIN
  IF p_a_id IS NULL OR p_b_id IS NULL OR p_a_id = p_b_id THEN RETURN; END IF;

  SELECT romkat_rule_key(a.name), romkat_rule_key(b.name)
    INTO v_a_key, v_b_key
  FROM products a, products b
  WHERE a.id = p_a_id AND b.id = p_b_id;

  IF v_a_key IS NULL OR v_b_key IS NULL THEN
    RAISE EXCEPTION 'romkat_capture_block_rule: begge produkter skal findes i products (%) / (%)', p_a_id, p_b_id;
  END IF;

  INSERT INTO fusion_rules (loser_key, winner_key, action, rule_source)
  VALUES (v_a_key, v_b_key, 'block', p_source),
         (v_b_key, v_a_key, 'block', p_source)
  ON CONFLICT (loser_key, winner_key, action) DO NOTHING;
END $$;

-- Kontrol: funktioner + tabel på plads
SELECT (SELECT count(*) FROM pg_proc WHERE proname = 'romkat_rule_key')            AS rule_key_fn_skal_vaere_1,
       (SELECT count(*) FROM pg_proc WHERE proname = 'romkat_capture_fusion_rule') AS capture_fn_skal_vaere_1,
       (SELECT count(*) FROM pg_proc WHERE proname = 'romkat_capture_block_rule')  AS block_fn_skal_vaere_1,
       (SELECT count(*) FROM information_schema.tables
        WHERE table_name = 'fusion_rules')                                          AS tabel_skal_vaere_1;

-- Eksempler på nøgler (visuel sanity: kendte navnevarianter skal kollidere)
SELECT romkat_rule_key('Havana Club Añejo 7 År Rom 70 cl 40%')  AS k1,  -- ventes 'havana club anejo 7'
       romkat_rule_key('Havana Club 7 years Rum 70 cl 40%')     AS k2,  -- ventes 'havana club 7' (≠ k1: anejo er reel differentiering)
       romkat_rule_key('havana-club-anejo-7-anos')              AS k3;  -- slug-sti: ventes = k1
