-- FUSIONS-KANDIDAT-VAGT v1 (2026-12-21): finder produktpar, der FORMODENTLIG er
-- samme flaske spredt over flere rækker (som Santiago/Abuelo-klyngerne).
--
-- Signatur: samme brand-token (signifikant ord, hædersord fjernet)
--          + samme alder (arabisk tal eller romertal normaliseret)
--          + samme volumen
-- Hædersord som 'anejo', 'gran', 'reserva', 'superior', 'rom/ron/rum' samt
-- landenavne er stop-ord: de betyder ikke det samme fra butik til butik.
--
-- Output er en KANDIDATLISTE til menneskelig gennemgang — ikke en autoløsning.
-- Ved tvivl: ingen fusion. Valideret mod dagens kendte klynger:
-- Abuelo 7 (5 rækker), Abuelo 12-fragmenterne m.fl. skal optræde her.
--
-- NB: unaccent-extension skal være enablet (Supabase: enable i Dashboard).

WITH norm AS (
    SELECT
        p.id, p.slug, p.name, p.volume_ml, p.abv,
        -- romertal → arabisk (længste først, så 'xiii' ikke rammer af 'xii')
        regexp_replace(
        regexp_replace(
        regexp_replace(
        regexp_replace(
        regexp_replace(
        regexp_replace(
        regexp_replace(
            lower(coalesce(unaccent(p.name), p.name)),
            'xiii', '13', 'g'), 'xii', '12', 'g'),
            'xv', '15', 'g'), 'vii', '7', 'g'),
            'vi', '6', 'g'), 'iv', '4', 'g'), 'iii', '3', 'g') AS name_norm,
        -- alder: første tal efterfulgt af alders-ord (ar, yo, yrs, years, anos) — ellers NULL
        coalesce(
            (regexp_match(p.name, '(\d{1,2})\s*(?:ar\b|yo\b|yrs\b|years?\b|anos\b|años\b|a\.o\b)', 'i'))[1],
            (regexp_match(p.name, '(?:xiii|xii|xv|vii)\b', 'i'))[1]
        )::int AS age
    FROM products p
),
toks AS (
    SELECT
        n.id, n.slug, n.name, n.volume_ml, n.abv, n.age,
        -- signifikante tokens: længde >= 4, stop-ord fjernet, tal fjernet
        array(
            SELECT DISTINCT t
            FROM regexp_split_to_table(n.name_norm, '[^a-zæøå0-9]+') AS t
            WHERE length(t) >= 4
              AND t !~ '^\d+$'
              AND t NOT IN (
                  'anejo', 'gran', 'reserva', 'superior', 'especial', 'premium',
                  'years', 'anos', 'rom', 'rum', 'dark', 'aged', 'edition',
                  'panama', 'cuba', 'nicaragua', 'jamaica', 'guatemala',
                  'barbados', 'guyana', 'dominikansk', 'spirits', 'sample',
                  'miniature', 'gaveaeske', 'gaveask', 'selection', 'single',
                  'collection', 'limited', 'solera', 'blended', 'pure',
                  'cask', 'finish', 'barrel', 'navy', 'spiced', 'black',
                  'gold', 'white', 'original', 'overproof', 'proof', 'blend',
                  'double', 'triple', 'small', 'batch', 'best', 'distillery'
              )
        ) AS tokens
    FROM norm n
),
-- Token-raritet: kun tokens der optræder i <= 25 produkter må skabe kandidatur.
-- Dræber generiske ord (cask, finish, barrel, reserve...) som ellers parer
-- tusindvis af 700 ml-flasker med alder NULL mod hinanden.
rare AS (
    SELECT t, count(*) AS freq
    FROM toks, unnest(tokens) AS t
    GROUP BY t
    HAVING count(*) <= 25
),
raretoks AS (
    SELECT n.id, n.slug, n.name, n.volume_ml, n.abv, n.age,
           array(SELECT t FROM unnest(n.tokens) AS t WHERE t IN (SELECT rare.t FROM rare)) AS tokens
    FROM toks n
    WHERE EXISTS (SELECT 1 FROM unnest(n.tokens) AS t WHERE t IN (SELECT rare.t FROM rare))
)
SELECT
    a.name AS produkt_a, a.slug AS slug_a,
    b.name AS produkt_b, b.slug AS slug_b,
    a.volume_ml, a.age, a.abv AS abv_a, b.abv AS abv_b,
    array(SELECT unnest(a.tokens) INTERSECT SELECT unnest(b.tokens)) AS faelles_tokens
FROM raretoks a
JOIN raretoks b ON a.id < b.id
    AND a.volume_ml = b.volume_ml
    AND coalesce(a.age, -1) = coalesce(b.age, -1)
    AND a.tokens && b.tokens
ORDER BY cardinality(array(SELECT unnest(a.tokens) INTERSECT SELECT unnest(b.tokens))) DESC,
         a.name, b.name
LIMIT 300;
