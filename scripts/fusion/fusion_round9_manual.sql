-- ============================================================
-- FUSIONSRUNDE 9, MANUEL — godkendte klynger (2026-12-20)
--
-- Kilde: fusion_round9_candidates.sql (Liste A/B/B2/C) +
-- par-for-par-gennemgang godkendt af Jonas 2026-12-20 +
-- pris-baseret tvivl-opklaring (Fanø 409 kr = 70 cl flasker,
-- Abuelo Two Oaks 579 kr, Napoleon 599-745 kr, Malteco 25
-- 749 kr, Esclavo XO 349 kr — alle 70 cl) + bonus-fangster fra
-- Esclavo/Maltece-opslag (20 cl-minier og 50 cl XO Cask).
--
-- Teknik: klynger angives med 8-tegns UUID-PRÆFIKS. Scriptet
-- løser hver præfiks til præcis ét produkt og AFBRYDER hvis et
-- præfiks matcher 0 eller >1 produkt (tastefejl-vagt).
--
-- Keeper-regel (runde 6s-præcedens): bedste datakvalitet —
-- volumen > abv > billede, derefter mindste id. NULL-backfill
-- udfylder keeperens mangler fra taberne.
--
-- Konfliktmodel v2 (fusion_round6_supplement.sql): ét link pr.
-- (klynge, butik) blandt ALLE klyngens links; priser overføres
-- med scraped_at-dedupe; URL-konflikt-vagt på flytning.
--
-- Redirect-fangst FØR sletning i persistent tabel
-- romkat_redirects_20261220 (runde 7/8-lærereglen) — kopier
-- resultatet til next.config.ts efter commit.
--
-- AFVIST (journal — fuses IKKE):
--  * CDI Jamaica Navy "4 års" (14d81ff5) — to butikker siger 4 år,
--    alder uverificerbar: ved tvivl ingen fusion. PDP-tjek køen.
--  * Alle Hampden single casks #400/#638/#440/#890/#1217,
--    årgange (GH 2023/24/26), The Younger 3 L, MAGNUM-varianter
--    (Wild 8/9, CDI Jamaica 5 år), ECO Pouch, miniaturer der
--    IKKE er angivet som klynge her, gaveæsker/kits (Esclavo
--    Trio, XO Cask gaveæske ef346b04, Patridom Cognac 2022/23),
--    årgangs/alders/fad/ABV-kryds — se chat-journal 2026-12-20.
--  * Rum Nation Peruano-mini (7248c0d8) findes ikke længere i DB
--    (0 rækker i opslag) — intet at rette.
--
-- EFTER KØRSEL: redirects til next.config.ts, deploy, kontrolqueryer
-- (K1-K6), derefter PDP-køen (Brugal Maestro ABV 41,2 vs 45).
-- ============================================================

BEGIN;

-- Kontrol 0: sundhedstjek — ret database?
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion9m_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- 0) Redirect-tabel (persistent — læs EFTER commit: query R1)
CREATE TABLE IF NOT EXISTS romkat_redirects_20261220 (taber_slug TEXT, keeper_slug TEXT);

-- ============ GODKENDTE KLYNGER (klynge, uuid-præfiks) ============
CREATE TEMP TABLE fusion9m_prefix (c text, px text);
INSERT INTO fusion9m_prefix (c, px) VALUES
-- Fanø
('fanoe_sohesten_70',      'b7983c5d'), ('fanoe_sohesten_70',      '0e7fb65d'),
('fanoe_havfruen_70',      '4133449d'), ('fanoe_havfruen_70',      '2a33e97c'),
('fanoe_havmanden_70',     '757e29d9'), ('fanoe_havmanden_70',     '1c456ee8'),
-- Brugal
('brugal_1888',            '35d00be4'), ('brugal_1888',            'd71b4689'),
('brugal_maestro',         '12dd395f'), ('brugal_maestro',         'eb1f7c6b'), ('brugal_maestro',         'ddd88035'),
-- Abuelo
('abuelo_7',               '92fd9c5b'), ('abuelo_7',               '2f01fd6f'), ('abuelo_7',               'daf7985d'), ('abuelo_7',               'e8a83b9e'),
('abuelo_12_gran_res',     '28dc827e'), ('abuelo_12_gran_res',     '376937c3'), ('abuelo_12_gran_res',     'a45ad2e0'),
('abuelo_two_oaks_70',     'f416dcb4'), ('abuelo_two_oaks_70',     '6cccbfec'), ('abuelo_two_oaks_70',     'afdf6c03'), ('abuelo_two_oaks_70',     '794df303'),
('abuelo_three_angels',    '50724222'), ('abuelo_three_angels',    '9b4dd8c0'),
('abuelo_napoleon_70',     '8891e0b3'), ('abuelo_napoleon_70',     'e71c5c69'), ('abuelo_napoleon_70',     '667ff0ca'),
('abuelo_oloroso',         '461282dd'), ('abuelo_oloroso',         '48c34bb3'), ('abuelo_oloroso',         '5ded0a82'),
('abuelo_tawny',           '94ea15b9'), ('abuelo_tawny',           '04aaa743'), ('abuelo_tawny',           'ec1f204e'),
('abuelo_res_especial',    'a1d8a228'), ('abuelo_res_especial',    '799cd168'),
-- Opthimus
('opthimus_mwf15',         '902edc52'), ('opthimus_mwf15',         'aae03e75'), ('opthimus_mwf15',         'fde4b70f'), ('opthimus_mwf15',         '18240c62'), ('opthimus_mwf15',         'b9b35b6d'),
('opthimus_mwf25',         '83e5975e'), ('opthimus_mwf25',         '3f67eabf'), ('opthimus_mwf25',         '2409e7f2'),
('opthimus_oporto15',      'eafc0bbb'), ('opthimus_oporto15',      'f9cc50e4'),
('opthimus_oporto25',      '28ffc106'), ('opthimus_oporto25',      '91de862f'), ('opthimus_oporto25',      'e1d2b7dc'),
-- Doorly's
('doorlys_3_white',        '07da08ea'), ('doorlys_3_white',        'd4ddfb1b'), ('doorlys_3_white',        'ea810997'),
('doorlys_5',              '73c8c45a'), ('doorlys_5',              'ff5bac14'),
('doorlys_8',              '52632d46'), ('doorlys_8',              'fcf892dd'),
('doorlys_12',             '1d7b637a'), ('doorlys_12',             '2a5734aa'), ('doorlys_12',             '994882e4'), ('doorlys_12',             '5e9c4fba'),
('doorlys_14',             '43ed8291'), ('doorlys_14',             '77c77729'), ('doorlys_14',             '1b7748a4'), ('doorlys_14',             '5d34700c'),
('doorlys_xo',             '1ffa950c'), ('doorlys_xo',             '5e2be219'),
-- Zafra
('zafra_master_res_30',    'e3819fb1'), ('zafra_master_res_30',    '4de0875c'), ('zafra_master_res_30',    'b21cc90e'),
-- A.H. Riise / Old St. Croix
('ahr_npu_black',         '486fe809'), ('ahr_npu_black',         'fb0c6f95'), ('ahr_npu_black',         'eeaefb3c'),
('ahr_kong_haakon',       '18b66e7a'), ('ahr_kong_haakon',       '77f04225'),
('ahr_frigate',           'ad71f05f'), ('ahr_frigate',           '84f0cb2a'),
('ahr_black_barrel',      '3f897435'), ('ahr_black_barrel',      'c9bcae6f'), ('ahr_black_barrel',      'b068b242'),
('ahr_naval_cadet',       '7d60ea0f'), ('ahr_naval_cadet',       '1218cf8a'), ('ahr_naval_cadet',       'a3559e9a'),
('ahr_black_coral',       '3bcdbc32'), ('ahr_black_coral',       '974a18d3'),
('ahr_xo_port_cask',      '4e7cd0b2'), ('ahr_xo_port_cask',      '215e7392'),
('ahr_175_anniversary',   '90ac9b65'), ('ahr_175_anniversary',   '3cdcb867'),
('ahr_npu_very_rare',     '2cdabc63'), ('ahr_npu_very_rare',     'eae9cf78'),
-- Compagnie des Indes
('cdi_jamaica_navy',      '934d76db'), ('cdi_jamaica_navy',      'cf0a9c0e'), ('cdi_jamaica_navy',      '6cbd880f'),
('cdi_jamaica_5',         'ce13911c'), ('cdi_jamaica_5',         '680b4a1c'),
('cdi_latino_4',          'c2ec8dd1'), ('cdi_latino_4',          'd9ae5915'),
('cdi_pacifico',          'c7d0ef3b'), ('cdi_pacifico',          '97d44441'),
('cdi_guyana_armagnac',   '4e7830b4'), ('cdi_guyana_armagnac',   '244838a2'),
('cdi_guyana_14',         '1eb9fd92'), ('cdi_guyana_14',         '0178fea2'),
-- Romdeluxe
('romdeluxe_c1',          'd7aaf75f'), ('romdeluxe_c1',          'f13c25f3'),
('romdeluxe_c8',          '191609a2'), ('romdeluxe_c8',          '580359c3'),
('romdeluxe_c10',         '9fdbb18a'), ('romdeluxe_c10',         'a689ddac'),
('romdeluxe_c12',         'f1566155'), ('romdeluxe_c12',         'd68eae51'),
('romdeluxe_c14',         '190e1e7d'), ('romdeluxe_c14',         'a9b8af92'),
('romdeluxe_c15',         'e643b0d3'), ('romdeluxe_c15',         '532fb35c'),
('wild_30',               '73f33ff8'), ('wild_30',               'd268e971'),
('wild_40',               'fc8ef037'), ('wild_40',               'a7e0758b'),
('wild_origins_5',        'f9d7ece4'), ('wild_origins_5',        '5bd4406a'),
('selected_2',            '52612033'), ('selected_2',            '2b4025a1'),
('selected_4',            '2f33ca36'), ('selected_4',            'dddda0ff'),
('ltd_batch_nicaragua21', 'fba4914f'), ('ltd_batch_nicaragua21', '1181b548'),
('ltd_batch_ghana',       'd85d536c'), ('ltd_batch_ghana',       '69e9468b'),
('sbs_dominicana',        '01034370'), ('sbs_dominicana',        '2fd8e172'),
-- Hampden
('hampden_gh_2025',       '13c3ee2c'), ('hampden_gh_2025',       '7e53f179'),
('hampden_lrok_2010',     'd601b442'), ('hampden_lrok_2010',     '5435e1d4'), ('hampden_lrok_2010',     '83ceaf7d'),
('hampden_hlcf_classic',  '3a11c4e8'), ('hampden_hlcf_classic',  '3b3fd2e8'), ('hampden_hlcf_classic',  '4339efbe'),
('hampden_1753',          'f97b82f4'), ('hampden_1753',          'e033efd3'), ('hampden_1753',          '13d316d7'),
('hampden_pagos_b3',      '5d311c8b'), ('hampden_pagos_b3',      '9685f213'),
('hampden_pagos_b4',      '418642bb'), ('hampden_pagos_b4',      '790506d9'),
('hampden_swallowtail',   '50973fbe'), ('hampden_swallowtail',   'bbd7f377'),
('hampden_sister_665',    '8ee8c37b'), ('hampden_sister_665',    '4ca0499f'),
-- Planteray / Plantation / Bayou
('planteray_sealander',   '140eee2f'), ('planteray_sealander',   '581fdeac'), ('planteray_sealander',   'a247eab1'),
('planteray_3_stars',     '97b26a87'), ('planteray_3_stars',     '2490ec55'), ('planteray_3_stars',     'eb803939'),
('planteray_orig_dark',   '0b0a9d78'), ('planteray_orig_dark',   '221bc442'), ('planteray_orig_dark',   '634eb0b4'),
('planteray_cut_dry',     'f1bee8dd'), ('planteray_cut_dry',     '8602eab3'),
('planteray_oftd',        '1aaceb32'), ('planteray_oftd',        '3097a138'),
('mister_fogg',           'eb453b9e'), ('mister_fogg',           '2f293987'), ('mister_fogg',           'cee96f04'),
('planteray_trin_2003',   '0a06c2c2'), ('planteray_trin_2003',   '6da58950'),
('planteray_ping_x',      '337c35c7'), ('planteray_ping_x',      '26732ede'),
('planteray_grenada_17',  'c17109a2'), ('planteray_grenada_17',  '1cfbd7ee'), ('planteray_grenada_17',  '46ad4105'),
('planteray_lp_ping_16',  'bcdc8942'), ('planteray_lp_ping_16',  '967d1f3b'),
('planteray_guyana_2007', '4ccc42eb'), ('planteray_guyana_2007', 'db0fda8c'),
('planteray_venez_2010',   '17ed5148'), ('planteray_venez_2010',   '0f6eb48c'),
('planteray_extreme_5',   'e0a1ec33'), ('planteray_extreme_5',   '7fd92334'),
('planteray_black_2025',  '6cd4ae21'), ('planteray_black_2025',  '8de62983'),
('planteray_stce_1995',   'badb895d'), ('planteray_stce_1995',   'bb717951'),
('planteray_gran_anejo',  '535c7ec7'), ('planteray_gran_anejo',  '7f01e733'),
('bayou_spiced',          '64b38ee0'), ('bayou_spiced',          'd89d4dc6'),
-- Rum Nation
('rn_demerara_14',        '0b22f1c9'), ('rn_demerara_14',        '9065eb7f'), ('rn_demerara_14',        '3c9aeeba'),
('rn_panama_10',          'c44f2319'), ('rn_panama_10',          '4fa6f113'), ('rn_panama_10',          '0e85612d'),
('rn_panama_18',          'c85c7aca'), ('rn_panama_18',          '44836e54'), ('rn_panama_18',          'b3506482'),
('rn_guyana_7_cs',        '4e187c9e'), ('rn_guyana_7_cs',        'ca51e001'), ('rn_guyana_7_cs',        '1c8312db'),
('rn_barbados_8',         '6d5dc13a'), ('rn_barbados_8',         '576d060a'), ('rn_barbados_8',         '66f46bcf'),
('rn_jamaica_5',          '648d7688'), ('rn_jamaica_5',          'c3c86139'),
('rn_jamaica_5_sherry',   '418b1b41'), ('rn_jamaica_5_sherry',   'e9702956'),
('rn_jamaica_5_cs',       '53019e13'), ('rn_jamaica_5_cs',       '7500932a'),
('rn_guadeloupe_blanc',   '742f33a0'), ('rn_guadeloupe_blanc',   '1e948d98'),
-- Ron Cueva
('cueva_sistema_8',       '4abfad5f'), ('cueva_sistema_8',       '20b97d71'),
('cueva_sistema_12',      '122694d0'), ('cueva_sistema_12',      '13e99a52'),
('cueva_sistema_30',      'edeba728'), ('cueva_sistema_30',      '7205a9e5'),
('cueva_san_blas_12',     '468e6ef3'), ('cueva_san_blas_12',     '501caf20'), ('cueva_san_blas_12',     'e6ac7857'),
('cueva_chagres_25',      '096faf42'), ('cueva_chagres_25',      '66e22de4'), ('cueva_chagres_25',      '58498145'),
('cueva_las_perlas_18',   '8c067dad'), ('cueva_las_perlas_18',   '54c50eb7'),
-- Patridom
('patridom_res_especial', '93be3953'), ('patridom_res_especial', 'c8266fee'), ('patridom_res_especial', '1ae9cfba'),
('patridom_seleccion_12', '12dace44'), ('patridom_seleccion_12', '5e8680b0'),
('patridom_xo_marsala',   'd4d389e1'), ('patridom_xo_marsala',   'e078c8d6'),
('patridom_xo_tawny',     '0589c9f5'), ('patridom_xo_tawny',     '76349508'),
-- Black Tot, Diplomatico, Millonario
('black_tot_finest',      '2f4275c1'), ('black_tot_finest',      '0b7443be'),
('black_tot_mbr_2022',    '1a89baf3'), ('black_tot_mbr_2022',    'f51dbc84'),
('diplomatico_barbet_2',  '90f5d143'), ('diplomatico_barbet_2',  '9afc8011'),
('millonario_15',         '9ba94482'), ('millonario_15',         'cdd86043'), ('millonario_15',         '13c386d0'), ('millonario_15',         'a438178f'),
('millonario_xo',         'a4634c4b'), ('millonario_xo',         '7400e43c'), ('millonario_xo',         '4727637d'),
('millonario_cincuenta',  'c5c67895'), ('millonario_cincuenta',  'c1d2016a'), ('millonario_cincuenta',  'c8c5f2bc'),
-- Ron Sostenible, Quorhum, Cartavio, ERP
('sostenible_15',         '0ca72a5d'), ('sostenible_15',         'd0e987cd'), ('sostenible_15',         '1afc6d60'), ('sostenible_15',         '01cafa6b'),
('sostenible_8',          '0b9c30b4'), ('sostenible_8',          '86f12ed3'),
('sostenible_triple_8',   '8a7b877d'), ('sostenible_triple_8',   'cd1d3087'),
('quorhum_12',            '62e67ef0'), ('quorhum_12',            'bc67889e'),
('cartavio_12',           '69b4c95d'), ('cartavio_12',           'e6447519'), ('cartavio_12',           'e2e0b6bf'),
('cartavio_xo_18',        '5931caeb'), ('cartavio_xo_18',        'a2a299f3'),
('erp_12',                '2ead0054'), ('erp_12',                '8cab3c52'),
('erp_22',                'cfc76abf'), ('erp_22',                'b560a9a5'),
('erp_15',                '3f4cdcbb'), ('erp_15',                'fcd29db4'),
-- Øvrige
('zacapa_la_pasion',      'bc538c3e'), ('zacapa_la_pasion',      'fd5c6bdd'), ('zacapa_la_pasion',      '406cdd08'),
('barcelo_imperial',      '349b8ebb'), ('barcelo_imperial',      '64534108'),
('puntacana',             '1c40ad2a'), ('puntacana',             '0b63ddc0'),
('ron_1914_gatun',        'ab711bb1'), ('ron_1914_gatun',        '5cec895f'),
('el_dorado_12',          '7cc909ed'), ('el_dorado_12',          '69ec39ac'),
('el_dorado_15_hrskov',   '5ceeb3be'), ('el_dorado_15_hrskov',   '5aa25ffe'),
('austrian_empire_18',    '2a040e7e'), ('austrian_empire_18',    'c45c4cda'),
('smith_cross',           '1c1c71bd'), ('smith_cross',           '7b5ae66b'),
('appleton_8',            '9458266a'), ('appleton_8',            '468f8d7e'),
('appleton_12',           '550125d3'), ('appleton_12',           'ccee87b1'),
('appleton_2002',         'bc7567a4'), ('appleton_2002',         '9acc6b8f'),
('english_harbour_sherry','17e8d23b'), ('english_harbour_sherry','77043c6b'),
('navy_island_xo',        'bb9b1a8f'), ('navy_island_xo',        '1925f921'), ('navy_island_xo',        '06332ce4'),
('nrj_cambridge_stce',    'a4a6bad7'), ('nrj_cambridge_stce',    '32684f90'), ('nrj_cambridge_stce',    'c454dc90'),
('autentico_nativo',      '188f4501'), ('autentico_nativo',      'a745f34a'),
('velier_guyana_2004',    '4b5cfaf9'), ('velier_guyana_2004',    'ebe8e97e'),
('foursquare_indomitas',  '5da33623'), ('foursquare_indomitas',  'c8ec3336'),
('foursquare_plenipot',  'ef6e998b'), ('foursquare_plenipot',  '7b42bea2'),
('adelphi_diamond',       'eff6f06e'), ('adelphi_diamond',       'c0b25954'),
('renaissance_alligator', '0f0f0a32'), ('renaissance_alligator', '9e86eb0d'),
('pussers_151',           '130a1d5a'), ('pussers_151',           'bdf9211b'),
('river_antoine',         '1d66a132'), ('river_antoine',         '1bb1924e'), ('river_antoine',         '517fa74b'),
('papalin_4',             '62df079b'), ('papalin_4',             '58fd5312'),
('clement_xo',            '416fc4b3'), ('clement_xo',            'bad60c13'),
('clement_canne_bleue',   '5f297971'), ('clement_canne_bleue',   'fe056e3c'),
('rhum_jm_xo',            '15588e31'), ('rhum_jm_xo',            '1799d654'),
('takamaka_kreol',        '4c7081a3'), ('takamaka_kreol',        'd81bc7fe'),
('takamaka_extra_noir',   '6149c355'), ('takamaka_extra_noir',   '13b9920a'),
('macnairs',              '88088a99'), ('macnairs',              'f96991b8'),
('pampero_aniversario',   '48205dcd'), ('pampero_aniversario',   'c6ec765d'),
('great_dane_white',      '763afcad'), ('great_dane_white',      '5bc1d0c3'),
('great_dane_extra_sweet','54507fba'), ('great_dane_extra_sweet','982b76bb'),
('espero_orange',         '96ffb9ad'), ('espero_orange',         '61d6f337'),
('volbeat_std',           '5bea2f00'), ('volbeat_std',           '0740ae29'),
('rammstein_cognac',      'd1811820'), ('rammstein_cognac',      'fadeb4d9'),
('mezclado_jule_50',      'a0041f99'), ('mezclado_jule_50',      '005f834a'), ('mezclado_jule_50',      '787a6410'),
('mezclado_jule_ltd_70',  '136fd547'), ('mezclado_jule_ltd_70',  '22025ad6'),
('mezclado_prestige',     '471cddb5'), ('mezclado_prestige',     '70482b75'),
('ron_cristobal_sherry25','f51096dc'), ('ron_cristobal_sherry25','cbb1d1e9'),
-- Pris-opklarede tvivl-sager (70 cl bekræftet via prisniveau)
('malteco_25_70',         '06e099f1'), ('malteco_25_70',         '0723a2b8'),
('esclavo_xo_70',         '450cc028'), ('esclavo_xo_70',         '4d289994'),
-- Bonus-fangster fra opslag 2026-12-20
('esclavo_xo_mini_20',    'cf07c241'), ('esclavo_xo_mini_20',    '978dd5aa'),
('malteco_25_mini_20',    '9c9d2c3d'), ('malteco_25_mini_20',    'e1cb2460'),
('esclavo_xo_cask_50',    '6cd4cd43'), ('esclavo_xo_cask_50',    '522d3112');

-- Løs præfikser til fulde UUID'er (vagt: præcis ét match pr. præfiks)
CREATE TEMP TABLE fusion9m_clusters AS
SELECT f.c, f.px, p.id AS m
FROM fusion9m_prefix f
JOIN products p ON p.id::text LIKE f.px || '%';

DO $$ BEGIN
  IF (SELECT count(*) FROM fusion9m_prefix) <> (SELECT count(*) FROM fusion9m_clusters) THEN
    RAISE EXCEPTION 'PRÆFIKS-FEJL: mindst ét præfiks matcher 0 eller >1 produkt — AFBRUDT';
  END IF;
  IF EXISTS (SELECT 1 FROM fusion9m_clusters GROUP BY m HAVING count(*) > 1) THEN
    RAISE EXCEPTION 'PRÆFIKS-FEJL: samme produkt i flere klynger — AFBRUDT';
  END IF;
END $$;

-- Verifikation: ABV-afvigere i klyngerne (må gerne være 0 rækker;
-- kendt: Brugal Maestro 41,2 vs 45 — identitet bekræftet via pris)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion9m_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion9m_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion9m_keeper AS
SELECT c, (
  SELECT m FROM fusion9m_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion9m_clusters) fc;

-- NULL-backfill: keeper udfylder volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion9m_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion9m_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL v2: ét link pr. (klynge, butik) ============
CREATE TEMP TABLE fusion9m_loser AS
SELECT ll.c, ll.keeper, ll.link_id, ll.retailer_id, ll.rn,
       (SELECT kl.id FROM product_retailer_links kl
         WHERE kl.product_id = ll.keeper AND kl.retailer_id = ll.retailer_id
         LIMIT 1) AS keeper_link
FROM (SELECT fc.c, k.keeper, l.id AS link_id, l.retailer_id,
             row_number() OVER (PARTITION BY fc.c, l.retailer_id
                                ORDER BY l.id) AS rn
      FROM fusion9m_clusters fc
      JOIN fusion9m_keeper k ON k.c = fc.c
      JOIN products p ON p.id = fc.m AND p.id <> k.keeper
      JOIN product_retailer_links l ON l.product_id = p.id) ll;

CREATE TEMP TABLE fusion9m_target AS
SELECT c, retailer_id, keeper, keeper_link,
       min(link_id::text) FILTER (WHERE rn = 1)::uuid AS canon_link,
       COALESCE(keeper_link, min(link_id::text) FILTER (WHERE rn = 1)::uuid) AS target
FROM fusion9m_loser
GROUP BY c, retailer_id, keeper, keeper_link;

-- 1) Priser fra overskydende taber-links (rn>1) overføres til target
UPDATE prices pr
SET link_id = t.target
FROM fusion9m_loser ll
JOIN fusion9m_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.link_id <> t.target
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion9m_loser ll
JOIN fusion9m_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.link_id <> t.target;

-- 2) Kanoniske taber-links hvor keeperen har eget link fra butikken
UPDATE prices pr
SET link_id = t.target
FROM fusion9m_loser ll
JOIN fusion9m_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE pr.link_id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = t.target
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion9m_loser ll
JOIN fusion9m_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NOT NULL;

-- 3) Resterende kanoniske links flyttes til keeperen (URL-vagt)
UPDATE product_retailer_links l
SET product_id = ll.keeper
FROM fusion9m_loser ll
JOIN fusion9m_target t ON t.c = ll.c AND t.retailer_id = ll.retailer_id
WHERE l.id = ll.link_id
  AND ll.rn = 1 AND t.keeper_link IS NULL
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- 3b) SLUG-FANGST FØR SLETNING (runde 7/8-lærereglen)
INSERT INTO romkat_redirects_20261220
SELECT DISTINCT t.slug, k.slug
FROM fusion9m_clusters fc
JOIN fusion9m_keeper kp ON kp.c = fc.c
JOIN products t ON t.id = fc.m
JOIN products k ON k.id = kp.keeper
WHERE fc.m <> kp.keeper
  AND t.slug IS NOT NULL AND t.slug <> k.slug;

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion9m_clusters fc
JOIN fusion9m_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed (SIDSTE query før COMMIT — den ses i UI)
SELECT
  (SELECT produkter FROM fusion9m_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion9m_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM products p
   WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id)) AS foraedloese,
  (SELECT count(*) FROM fusion9m_target WHERE keeper_link IS NOT NULL) AS konfliktbutikker,
  (SELECT count(*) FROM romkat_redirects_20261220) AS redirects;

COMMIT;

-- ============================================================================
-- KONTROLLER (kør HVER FOR SIG efter COMMIT)
-- ============================================================================

-- R1: redirect-listen til next.config.ts (kopier til Vibe)
-- SELECT taber_slug, keeper_slug FROM romkat_redirects_20261220 ORDER BY taber_slug;

-- K2: dovende links (skal være 0)
-- SELECT count(*) FROM product_retailer_links l
--  WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id);

-- K3: forældreløse produkter (forvent kun kendte gamle)
-- SELECT count(*) FROM products p
--  WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- K4: tvær-butiks-produkter (forvent stigning)
-- SELECT count(*) FROM (
--   SELECT l.product_id FROM product_retailer_links l
--   GROUP BY l.product_id HAVING count(DISTINCT l.retailer_id) > 1) x;

-- K5: klynge-rapport — keepere og navne (til journalen; temp-tabeller er væk,
--     men fusionen kan verificeres via navne-grupper)
-- SELECT count(*) AS redirects_total FROM romkat_redirects_20261220;
