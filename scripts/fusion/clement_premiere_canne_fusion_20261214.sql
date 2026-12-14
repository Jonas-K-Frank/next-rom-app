-- FUSION (kirurgisk, eksplicitte id'er): Clément Premiere Canne
--   KEEPER: d0e7d500-828b-4f29-9697-6b0fcd5bc720
--           "Clement Premiere Canne Rhum Agricole Martinique Hvid Rom 70 cl 40%"
--           (Whisky.dk — bevarer description/tekst, jf. Jonas' beslutning)
--   TABER:  ca3474fe-6119-47aa-91ea-39e7087b249a
--           "Clément Rhum Blanc Agricole, Martinique 40%" (Uhrskov, volume NULL)
--   Samme flaske: Cléments 40% hvide rhum agricole (Premiere Canne).
--
--   RØRES IKKE (ægte separate produkter, verifikeret 2026-12-14):
--   Canne Bleue 2021/2022/2023 + uden årgang (50%), Canne Bleu mini 5cl,
--   Rhum Blanc BiB 3L 50%, Clément Rhum Blanc 50% 1L (Whiskyeksperten).
--
--   Fag-forklaring på 23505-forsøget: navne-ILIKE '%Rhum Blanc%' matchede
--   hele Juuls-familien → flere Juuls-links ville flyttes i samme statement,
--   og vagten (NOT EXISTS) ser kun statement-start-snapshot → konflikt.
--   LEVEREGLE: i navnerige familier bruges eksplicitte produkt-id'er.
--
--   NB: taber-slug "clement-rhum-blanc-agricole-martinique" skal have
--   301-redirect til keeper-slug "clement-premiere-canne-rhum-agricole-martinique-hvid-rom"
--   i next.config.ts redirects() (runde 6-reglen).
--
-- Kør i frisk Supabase-editor-tab; kontrolqueryerne til sidst køres SEPARAT.

BEGIN;

-- 1. Flyt Uhrskov-linket til keeperen (én butik = ét link; ingen
--    konflikt mulig: keeperen har kun Whisky.dk-link)
UPDATE product_retailer_links
SET product_id = 'd0e7d500-828b-4f29-9697-6b0fcd5bc720'
WHERE product_id = 'ca3474fe-6119-47aa-91ea-39e7087b249a';

-- 2. Slet taber-produktet (nu linkløst; priser fulgte med linket)
DELETE FROM products
WHERE id = 'ca3474fe-6119-47aa-91ea-39e7087b249a';

COMMIT;

-- KONTROL 1 (kør separat): keeperen har nu begge forhandlere
SELECT p.id, p.name, p.volume_ml, p.abv, p.slug,
       count(DISTINCT l.retailer_id) AS forhandlere
FROM products p
JOIN product_retailer_links l ON l.product_id = p.id
WHERE p.id = 'd0e7d500-828b-4f29-9697-6b0fcd5bc720'
GROUP BY 1, 2, 3, 4, 5;

-- KONTROL 2 (kør separat): 0 dovende links
SELECT count(*) AS dovende
FROM product_retailer_links l
LEFT JOIN prices pr ON pr.link_id = l.id
WHERE pr.link_id IS NULL;

-- KONTROL 3 (kør separat): Canne Bleue-familien urørt (7 Juuls-rækker)
SELECT count(*) AS canne_bleue_rækker
FROM products
WHERE name ILIKE '%Clement Rhum Blanc Canne Bleu%';
