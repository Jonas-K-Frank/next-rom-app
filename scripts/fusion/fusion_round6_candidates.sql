-- ============================================================
-- FUSIONSRUNDE 6 — KANDIDATLISTE (read-only, ingenting ændres)
-- Kør i Supabase SQL Editor EFTER fusion_round6_auto.sql og gennemgå
-- output sammen med Vibe.
--
-- To lister:
--  A) pg_trgm-bløde matches: similarity > 0.35, samme volumen-nøgle,
--     ABV ±0.5 — navnevarianter som v2-nøglen ikke fanger.
--  B) NULL-volumen vs. reelle volumen: samme v2-navn, men den ene har
--     volume 0/NULL og den anden fx 700. BUTIK 19-24-PROFIL:
--     Supervin 131, Silkevin 118, KJ 51, LG Whisky 30, Vinenogco 23,
--     Havnens 10 er (næsten) alle uden volumen → listen er stor; kun
--     ABV-stemmer (>0 og ±0.5) eller begge-NULL/0 vises som "sikre".
--
-- Jonas's princip: VED TVIVL INGEN FUSION — kun id-par vi er 100 % sikre
-- på er samme flaske fuseres (manuel script bygges herefter).
-- Prioriteret: matches med de seks nye butikker først (ny_butik-kolonne).
-- ============================================================

-- ---------- LISTE A: pg_trgm bløde kandidater (nye butikker først) ----------
SELECT a.id AS id_a, a.name AS navn_a, a.volume_ml AS vol_a, a.abv AS abv_a,
       b.id AS id_b, b.name AS navn_b, b.volume_ml AS vol_b, b.abv AS abv_b,
       round(similarity(a.name, b.name)::numeric, 2) AS sim,
       (r1.base_url ~ '(kjaersommerfeldt|supervin|havnens|lgwhisky|silkevin|vinenogco)'
        OR r2.base_url ~ '(kjaersommerfeldt|supervin|havnens|lgwhisky|silkevin|vinenogco)') AS ny_butik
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

-- ---------- LISTE B2: NULL-volumen vs NULL-volumen på tværs af butikker ----------
-- (samme v2-navn, begge uden volumen — normalt fanget af auto-nøglen, men tjek
--  ABV-afvigelser der blokerede den: samme navn, ABV afvigende > 0.5)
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
