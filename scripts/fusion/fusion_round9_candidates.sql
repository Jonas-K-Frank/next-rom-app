-- ============================================================
-- FUSIONSRUNDE 9 — KANDIDATLISTE (read-only, ingenting ændres)
-- Kør i Supabase SQL Editor EFTER fusion_round9_auto.sql og gennemgå
-- output sammen med Vibe.
--
-- Nye butikker denne runde (Etape 3): Bergs (25), Gila (26), Glud (27),
-- Vordingborg (28), Hr. Skov (29). Profiler: Bergs 44/52, Gila 20/21,
-- Glud 42/48, Vordingborg 44/52, Hr. Skov 26/35 uden volumen →
-- Liste B er hovedmotoren (runde 7-bevist model).
--
-- Kendte klynger der SKAL dukke op (Jonas' gennegangsfokus):
--  * Opthimus: 10 klynger (MWF15: 5 butikker, Oporto15: 3, Oporto25: 5,
--    MWF25: 4, 21MCL: 6, 25SCL: 5 m. ABV-konflikt 38/42,2/45,1 → PDP-tjek,
--    12MS: 3, 15 Res Laude: 2, Gaveæske 6x2cl: 2)
--  * Black Tot Navy Rum: Hr. Skov ↔ Uhrskov (12.995 vs ? — PRIS-tjek,
--    muligvis forskellige årgange/udgaver: ved tvivl ingen fusion)
--  * PDP-verificeringer: Skotlander High Ester 75% (NULLet i h3),
--    Romdeluxe Wild Series No. 57 (84,5% "No. 57" = serienummer),
--    Ron Sostenible 12/15 (Bergs ↔ Vordingborg), Diplomatico RE 70cl,
--    El Dorado 12/15, Doorly's 8/XO, Havana Club 7, Zafra Master 30,
--    Rum Nation-familien, Planteray-vintages, Hampden, CDI-rækker.
--
-- Jonas's princip: VED TVIVL INGEN FUSION.
-- Prioriteret: matches med de fem nye butikker først (ny_butik-kolonne).
-- ============================================================

-- ---------- LISTE A: pg_trgm bløde kandidater (nye butikker først) ----------
SELECT a.id AS id_a, a.name AS navn_a, a.volume_ml AS vol_a, a.abv AS abv_a,
       b.id AS id_b, b.name AS navn_b, b.volume_ml AS vol_b, b.abv AS abv_b,
       round(similarity(a.name, b.name)::numeric, 2) AS sim,
       (r1.base_url ~ '(bergs-vinimport|gilavin|gludvin|vordingborgvinhandel|hrskov)'
        OR r2.base_url ~ '(bergs-vinimport|gilavin|gludvin|vordingborgvinhandel|hrskov)') AS ny_butik
FROM products a
JOIN products b ON a.id < b.id
  AND COALESCE(a.volume_ml, 0) = COALESCE(b.volume_ml, 0)
  AND abs(COALESCE(a.abv, 0) - COALESCE(b.abv, 0)) <= 0.5
  AND similarity(a.name, b.name) > 0.35
JOIN product_retailer_links la ON la.product_id = a.id
JOIN retailers r1 ON r1.id = la.retailer_id
JOIN product_retailer_links lb ON lb.product_id = b.id
JOIN retailers r2 ON r2.id = lb.retailer_id
GROUP BY a.id, a.name, a.volume_ml, a.abv, b.id, b.name, b.volume_ml, b.abv,
         similarity(a.name, b.name), r1.base_url, r2.base_url
ORDER BY ny_butik DESC, similarity(a.name, b.name) DESC
LIMIT 200;

-- ---------- LISTE B: NULL-volumen vs. reelle volumen, samme v2-navn ----------
-- visningsfilter: ABV stemmer (±0.5) ELLER begge ABV ukendte — ellers: tvivl.
SELECT a.id AS id_nullvol, a.name AS navn_nullvol, a.abv AS abv_a,
       b.id AS id_reelvol,  b.name AS navn_reelvol,  b.volume_ml AS vol_b, b.abv AS abv_b,
       normalize_name_v2(a.name) AS v2_navn,
       (abs(COALESCE(a.abv,0) - COALESCE(b.abv,0)) <= 0.5) AS abv_match
FROM products a
JOIN products b
  ON a.id <> b.id
 AND normalize_name_v2(a.name) = normalize_name_v2(b.name)
 AND COALESCE(a.volume_ml, 0) = 0
 AND COALESCE(b.volume_ml, 0) > 0
WHERE abs(COALESCE(a.abv, 0) - COALESCE(b.abv, 0)) <= 0.5
   OR (a.abv IS NULL AND b.abv IS NULL)
ORDER BY v2_navn
LIMIT 400;

-- ---------- LISTE B2: NULL-volumen vs NULL-volumen, ABV-afvigelse ----------
-- (samme v2-navn, begge uden volumen — auto-nøglen fangede kun dem med
--  matchende ABV; her er de afvigende til manuel vurdering)
SELECT a.id AS id_a, a.name AS navn_a, a.abv AS abv_a,
       b.id AS id_b, b.name AS navn_b, b.abv AS abv_b,
       normalize_name_v2(a.name) AS v2_navn
FROM products a
JOIN products b
  ON a.id < b.id
 AND normalize_name_v2(a.name) = normalize_name_v2(b.name)
 AND COALESCE(a.volume_ml, 0) = 0
 AND COALESCE(b.volume_ml, 0) = 0
 AND abs(COALESCE(a.abv, 0) - COALESCE(b.abv, 0)) > 0.5
ORDER BY v2_navn
LIMIT 100;

-- ---------- LISTE C: nye-butiks-fokus (NULL-volumen hos ny butik, pg_trgm-
-- match mod ALLE produkter med reelle volumen — fanger navnevarianter som
-- v2-nøglen munder, fx "Opthimus 15 Años Malt Whisky Finish" vs
-- "Opthimus 15 år Solera Malt Whisky Finish, Den Dominikanske Republik 43%") ----------
SELECT a.id AS id_ny, a.name AS navn_ny, a.abv AS abv_ny,
       b.id AS id_eks, b.name AS navn_eks, b.volume_ml AS vol_eks, b.abv AS abv_eks,
       round(similarity(a.name, b.name)::numeric, 2) AS sim,
       (abs(COALESCE(a.abv,0) - COALESCE(b.abv,0)) <= 0.5) AS abv_match
FROM products a
JOIN product_retailer_links la ON la.product_id = a.id
JOIN retailers r1 ON r1.id = la.retailer_id
JOIN products b ON COALESCE(a.volume_ml, 0) = 0 AND COALESCE(b.volume_ml, 0) > 0
               AND similarity(a.name, b.name) > 0.55
JOIN product_retailer_links lb ON lb.product_id = b.id
WHERE r1.base_url ~ '(bergs-vinimport|gilavin|gludvin|vordingborgvinhandel|hrskov)'
GROUP BY a.id, a.name, a.abv, b.id, b.name, b.volume_ml, b.abv,
         similarity(a.name, b.name)
ORDER BY similarity(a.name, b.name) DESC
LIMIT 300;
