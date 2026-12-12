-- ============================================================
-- FUSIONSRUNDE 6 (manuel) — godkendte klynger fra Liste A + B
-- (kørt 2026-12-12 efter Etape 2, butik 19-24)
--
-- Jonas-princippet: VED TVIVL INGEN FUSION. Alle klynger her er
-- manuelt godkendte af Jonas + Vibe 2026-12-12.
--
-- AFVIST (bliver IKKE fuseret — til journalen):
--  * Series-produkter: Malecon 12/15/18/21/25, Ron Cueva Sistema
--    8/12/18/25/30/33 (undtagen samme-Sistema-par), A.H. Riise
--    Founders Reserve No 1-6, Diplomatico Vintage 2005/07/08
--    (07/08 fuseres KUN med deres egen navnevariant), El Dorado
--    15/21/25 (alderen adskiller).
--  * Miniaturer: Abuelo XII Two Oaks 20cl, Abuelo XV Napoleon 20cl,
--    Malteco 25 20cl, Dos Maderas 5+3 20cl, Rum Nation Panama 10
--    35cl, Ron Esclavo XO 20cl.
--  * Gaveæske/kit vs. plain flaske: Dos Maderas +2 Glas, Ron Espero
--    Gavedåse, Dos Maderas 5+5 +Tasting Kit.
--  * "Old Edition"-varianter, Pusser's Spiced vs Black Label,
--    Santos Dumont Heritage vs Hors d'Age, Kirk & Sweeney
--    Gran Reserva Superior (3 forskellige produkter), Thin Blue
--    Line Denmark vs XO, Austrian Empire Reserve 1863 vs reserve.
--
-- Teknik (lært i runde 5, indbygget her):
--  * Keeper pr. klynge vælges på DATAKVALITET (volumen > ABV >
--    billede), tie-break mindste id — ikke bare mindste id.
--  * Keeper får backfill af volume_ml/abv/image_url fra klyngens
--    øvrige medlemmer FØR sletning (NULL'erne udfyldes).
--  * Fuld konfliktmodel: pr. (keeper, butik) vælges ét kanonisk
--    link; priser flyttes med NOT EXISTS-dedupe på scraped_at;
--    konflikt-links slettes til sidst.
--  * URL-konflikt-vagt: taber-links hvis product_url findes på et
--    produkt udenfor klyngen springes over og RAPPORTERES.
-- ============================================================

BEGIN;

-- Kontrol 0: normalize_name_v2 skal findes (bruges ikke her, men
-- sundhedstjek at vi er på rette database/tilstand)
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'normalize_name_v2') THEN
    RAISE EXCEPTION 'FORKERT DATABASE? normalize_name_v2 findes ikke — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion6_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- ============ GODKENDTE KLYNGER (cluster, medlem) ============
CREATE TEMP TABLE fusion6_clusters (c text, m uuid);
INSERT INTO fusion6_clusters (c, m) VALUES
-- A.H. Riise
('ah_riise_kong_haakon', '77f04225-8c44-4ea7-8987-419e555c82b8'),
('ah_riise_kong_haakon', '8ce1238c-cd13-4f1d-9e4e-86250ced142d'),
('ah_riise_black_barrel', '13e046bb-340c-4128-929b-9e0245b1d694'),
('ah_riise_black_barrel', '15fae2b9-167d-4917-9fd8-611676deecd5'),
('ah_riise_family_1838', '48693e1e-4141-413b-804e-6009200c3f93'),
('ah_riise_family_1838', 'be94b157-9dcc-4a2e-97fb-457d7afdaf0c'),
('ah_riise_175', '43424077-6341-46fb-ba98-c4958e13ee4b'),
('ah_riise_175', '67fa96a2-a544-45a8-9d41-15555c56479a'),
('ah_riise_port_cask', '215e7392-46b8-4c77-a9ea-1cc673310466'),
('ah_riise_port_cask', '8867060e-245a-4fee-af88-4905778c075a'),
('ah_riise_christmas', 'd89ed967-03e3-4487-ba92-ff4d2ff996dc'),
('ah_riise_christmas', 'e16da461-5b9b-43b4-951f-567338f08623'),
('ah_riise_ambre_dor', '6afb11ad-eae8-47c5-8d87-c14135fbac95'),
('ah_riise_ambre_dor', '7882f28e-68a2-4678-ace7-6c282884e524'),
-- Compañero
('companero_extra_anejo', '01ef29e9-af32-47d9-8670-b53b76bd38fb'),
('companero_extra_anejo', 'a20f658c-0415-478c-9c83-216677c3fe8e'),
('companero_elixir_extra', 'a778ac24-3550-41ac-ac5d-497c74efb8d3'),
('companero_elixir_extra', 'afb6dca0-d267-4d9d-9ec0-c659e4384b21'),
('companero_gran_reserva', 'c373f972-c346-4a42-8d87-acf2b1a35d29'),
('companero_gran_reserva', 'ce8a5941-4ae2-47df-8735-c0e56b3e9109'),
('companero_elixir_orange', '0d02753f-87e9-4ed5-b462-9f20fce14a9e'),
('companero_elixir_orange', '39f5c78b-a184-4ef4-af28-e8b0662d1edc'),
('companero_elixir_orange', '23c5f9a8-b60d-498c-9674-98e2b7e7ceb8'),
('companero_elixir_orange', '4cdf134e-74f7-4f4d-aa9f-1126ee620db0'),
-- Dos Maderas
('dos_maderas_origen_thailand', '560f23d6-8613-4658-905c-12aac3d29c66'),
('dos_maderas_origen_thailand', 'a8480298-9146-42b4-aea3-af6299c62ee7'),
('dos_maderas_5plus3', '38867831-6304-4541-b0eb-c8793e62a7a4'),
('dos_maderas_5plus3', '45617cc5-66ca-4884-bd65-990d1adb8a8a'),
('dos_maderas_5plus3', '237fa16c-064f-4a2a-b220-68291180a55e'),
('dos_maderas_seleccion_42', '4995e2e3-7a3a-46c9-95f9-2de2c8da5db1'),
('dos_maderas_seleccion_42', 'fab13b34-0a38-4545-b1ed-1a491f882727'),
('dos_maderas_seleccion_42', 'd600cbc9-d0e2-40b5-9d6b-7f4a55d4485e'),
('dos_maderas_5plus5', 'e5c9f1ab-f842-47c2-becc-63d1751abc7d'),
('dos_maderas_5plus5', '1287f9e9-7c9a-45ef-b5cb-5f0247a176ae'),
('dos_maderas_5plus5', 'eb7f2aff-e288-4426-a5b4-24e78446605b'),
('dos_maderas_luxus', '2139cc76-ab9a-469c-9ba1-34a49689e439'),
('dos_maderas_luxus', '73fa5e50-800c-48df-85b2-d3d5ca8e113d'),
('dos_maderas_luxus', '5e27b9e5-f832-4532-9e85-2b50f5a97ed6'),
-- Ron Cueva (samme Sistema = samme flaske)
('ron_cueva_sistema_8', '4abfad5f-bf03-480a-86fb-4ea3b860ac3d'),
('ron_cueva_sistema_8', '6386561b-f245-4ce5-8b96-4042c0c744a5'),
('ron_cueva_sistema_12', '122694d0-afc6-435d-9221-0f883950f7d8'),
('ron_cueva_sistema_12', '08370cd8-9985-4bd9-89d6-ed445ee9761f'),
-- Abuelo
('abuelo_centuria_30', '396a81f1-f538-4456-b7db-8677170ac6e2'),
('abuelo_centuria_30', 'b97efaf4-1738-4241-b905-e11003de5f7f'),
('abuelo_5', 'a1d8a228-e97c-4e28-8e59-faa060b34dc3'),
('abuelo_5', 'ea11f627-2a3d-4644-af37-90891e4d799a'),
('abuelo_7', '16b2e326-97c0-48f3-9922-bbddfc22274e'),
('abuelo_7', '84d50ca2-1c60-4a60-b210-da3d208f3518'),
-- Doorly's
('doorlys_12', '1d7b637a-1944-4b9d-8b79-ddf9b62caa46'),
('doorlys_12', '496c0118-dbde-475b-a838-959e264d8b3f'),
('doorlys_xo', 'cc5461dc-f0dc-4738-aa15-b1c0738e0d68'),
('doorlys_xo', '1ffa950c-605e-4fb0-996e-d5045540a5f9'),
-- Millonario
('millonario_10th_cincuenta', 'c5c67895-cd61-48a4-a51b-106bb179f796'),
('millonario_10th_cincuenta', 'dd237371-0f55-46af-8a77-34ddcdfb513d'),
('millonario_xo_solera', '46a30ee7-1fef-4e3c-a694-4f3e06446594'),
('millonario_xo_solera', 'b8c1fd42-f248-4119-b9d1-0ade8cf9ee18'),
('millonario_10th_gaveaeske', '42c0f2e3-f054-4d4e-8eb5-630f1be20504'),
('millonario_10th_gaveaeske', '4a35a573-6d11-4451-9eae-de6488d6034d'),
-- Quorhum
('quorhum_15', '0a60d251-f0df-4e70-aa2d-2653784be82d'),
('quorhum_15', 'cac0f4e8-2a32-4418-a4da-f1869ba066c5'),
('quorhum_23', 'a3791b58-9d7c-4fc8-a1e4-e1050f85736f'),
('quorhum_23', 'cc9be12e-7d30-4f7c-b791-6021516ab70e'),
-- Chairman's
('chairmans_forgotten', '8399063c-2d02-417f-be53-4add01098549'),
('chairmans_forgotten', 'ca61be6a-496a-4b82-b48e-3e5eb253435d'),
('chairmans_forgotten', '872af6f1-e054-4fbb-8d07-e999069021d6'),
('chairmans_1931', '1c8db2d6-8c2b-4067-b86c-4f6aa578b4b4'),
('chairmans_1931', '8b461c53-f748-45de-a878-88756fcbd56a'),
('chairmans_1931', '8adb4c6d-c66a-4b0a-b494-ead4f201abc6'),
-- Rum Nation
('rum_nation_venezuela_25', '53f31e5c-dc2e-43ef-80f9-69198a4c8993'),
('rum_nation_venezuela_25', '5ca04670-f8f5-4938-8536-96719fdab753'),
('rum_nation_panama_18', 'c85c7aca-bf20-48c0-b0a1-0a47ee2e325b'),
('rum_nation_panama_18', 'ccbc55ef-6ee3-4868-8f32-b5871b853cbf'),
('rum_nation_jamaica_5_sherry', '34715bbb-7e5b-463c-af0b-d6ccdabdbbad'),
('rum_nation_jamaica_5_sherry', '418b1b41-4fa4-4c02-9af9-948695092ca9'),
('rum_nation_jamaica_5_sherry', 'fa6ef8f0-7fca-4e5d-b902-1ebdf2a1ded0'),
-- Diplomatico
('diplomatico_vintage_2007', 'a7a7b1cb-24f2-4db9-83af-bc12a0adfcdc'),
('diplomatico_vintage_2007', 'ac23f554-4eb8-4c72-ac20-16aab8893fb4'),
('diplomatico_vintage_2007', 'b18a523f-8edd-48e9-93ba-98862990a34e'), -- B2: ABV null, samme flaske (SV 2007 = 43%)
('diplomatico_vintage_2008', 'aad7d721-490f-4d69-90d2-e1ec98bc6143'),
('diplomatico_vintage_2008', '7e2d1288-9704-4c44-b970-7a3095185d42'),
('diplomatico_familia', '26055bb4-3e8c-4009-994a-9c5edde9734c'),
('diplomatico_familia', 'a90c3313-f440-406b-897a-e35e12ce8344'),
('diplomatico_re_gaveroer', '4276f55c-ac17-4004-852b-4c0b6d557acd'),
('diplomatico_re_gaveroer', '5cc65165-5df6-49b6-9dad-48cb96d6d1cc'),
-- Stortaljer rest
('don_papa_single_island', 'a236fbb7-8810-4c4c-b6e8-9083ec5f896a'),
('don_papa_single_island', 'ea896af0-66ec-4ec7-a879-ddd55b8bb8bc'),
('el_dorado_21', '13636367-2598-48e7-9ae9-13a28be8391e'),
('el_dorado_21', '4515e831-ff52-4ff3-8607-768b52be5bd9'),
('el_dorado_25', 'b1c8a5c1-823f-4d8f-b2ba-ab2dd996c946'),
('el_dorado_25', 'a810af48-c1b3-4f90-a1d4-676e6823f89c'),
('brugal_1888', '2187b6e8-1ae0-41b1-acc6-e4a8ed5b929d'),
('brugal_1888', '2becb004-a088-4729-9f43-d1cbaff164cc'),
('navy_island_navy_strength', '6b779de5-89b4-4de4-878a-f198b361c536'),
('navy_island_navy_strength', 'af42e462-1285-4c01-99c4-9a0c2abe690e'),
-- Skotlander
('skotlander_barrel_aged', '6733a3a9-38b1-4a5d-836b-c4e0f835a57f'),
('skotlander_barrel_aged', 'ccaa6830-4967-4e04-b354-421d3e4c66a7'),
('skotlander_white_47', '5bc1d0c3-71f3-49c0-b9ea-faa1747b2d15'),
('skotlander_white_47', '96c60f49-8726-4439-9b8d-85808fd3568c'),
('skotlander_white_org_375', '8d34038c-6111-4508-93c0-527cbb352380'),
('skotlander_white_org_375', 'f94edd6a-f32e-434d-8990-0fc2a13e740a'),
-- Øvrige
('puntacana_xox', '75935cc1-5216-4ffe-a11e-224514355e11'),
('puntacana_xox', 'ca84f6c7-f93e-435b-8a86-febc655cbdfc'),
('islay_port_ellen_2022', '36b8a7e2-877b-433c-9b8a-28ad4846cc1f'),
('islay_port_ellen_2022', '78155652-d05f-44df-9077-eb4e9043f13e'),
('old_st_croix_thin_blue', '23e3bff3-0e3a-4066-b909-71abc196cf82'),
('old_st_croix_thin_blue', 'cfc9b7e0-f331-4630-92a9-c5185cc89ecb'),
('guyana_diamond_14', '054396f2-156d-4413-bdf9-d66bbb158a57'),
('guyana_diamond_14', 'e4c70b3f-7d1a-4752-9074-e1bfe855ccd3'),
('opthimus_mwf_25', '83e5975e-037b-4e0e-a9eb-dc2e411cbd87'),
('opthimus_mwf_25', 'e2a73a99-7391-4ece-bfa4-2ed832248ba3'),
('relicario_superior', '6fa026d5-b6da-4d94-bd7d-efaa5a23e7e2'),
('relicario_superior', '8c8d44d8-78b9-4c6c-9a37-4b86974e565d'),
('relicario_superior', '578168ff-07c1-4dbe-9edd-42f1fa51bb18'),
('patridom_reserva_especial', '552ecedb-2165-4bc4-af63-669e4edfa83a'),
('patridom_reserva_especial', '93be3953-735b-4a90-a986-0724fcd5de90'),
('patridom_elixir_de_ron', '1c2404a4-3528-47a8-98c1-ff5e08480762'),
('patridom_elixir_de_ron', 'be50fc6b-96af-4fdd-b1ed-73fe21bb0265'),
('patridom_gran_reserva', 'da53561e-58e6-4c7f-94f4-73a42cd5a72a'),
('patridom_gran_reserva', '180e03ac-a599-46db-a27d-0a2214b022a7'),
('autentico_nativo_overproof', '3ee39cc7-1236-4860-bb14-283e4048c9d3'),
('autentico_nativo_overproof', 'd744ff36-855d-41c6-ac62-b26da0a78dc7'),
('austrian_empire_solera_18', 'f2a6fc51-0a53-4e28-9233-3be3026abfe4'),
('austrian_empire_solera_18', 'fa1c1297-8d73-4dd9-a522-92dac774e4e9'),
('austrian_empire_solera_18', '53a33044-0327-45f0-ad74-b3322e030294'),
('austrian_empire_dahlerup', '3ac97170-5ab6-4c9a-bb43-4ea1576f67cb'),
('austrian_empire_dahlerup', 'db923e08-554d-4b1b-a257-2d36a3e2ac2a'),
('admiral_rodney_monarch', '26254d9a-1e51-4f68-92ac-ab3dc2c1a6a2'),
('admiral_rodney_monarch', '976a5905-6a6f-4e0d-a4f0-6c9a8326449c'),
('admiral_rodney_princessa', '8b7c2ff8-3aa6-4b09-a2fa-e79d70356484'),
('admiral_rodney_princessa', 'e4fd4fc1-7e53-4718-9214-6a3709b1bde8'),
('admiral_rodney_princessa', '07bbbdad-aa73-4c48-9a21-0a73245d7ffd'), -- B2: ABV null hos denne butik, samme flaske
('black_tot', 'af299ac6-3a58-47f0-83db-85359bf2d8a1'),
('black_tot', 'e17ff00e-3214-4545-a746-6e54353a1708'),
('infernal_club_sunrise', '41ba6e12-5730-43ee-b008-24cfd77a1d4d'),
('infernal_club_sunrise', '51a3a37b-3521-4113-a548-6dae4839c867'),
('kirk_sweeney_reserva', '28a7cdd7-62e4-4f91-b506-e70b700727ec'),
('kirk_sweeney_reserva', '4cabb23a-aba6-471e-9572-80d0707d8c7b'),
('kirk_sweeney_gran_reserva_superior', '073b5985-6341-46cf-b687-7fb271737b15'), -- B2: identiske navne, ABV null hos én butik
('kirk_sweeney_gran_reserva_superior', '6410f3de-3039-47df-9b9e-81b8fd278d7a'), -- B2
('planteray_fiji', '70513936-1705-4d4f-b6b1-fd953bc4cd8f'),
('planteray_fiji', '691f752f-d1ca-4404-9ba2-f979d24bb550'),
('planteray_pxxo', '1aab0e85-ec43-4807-a300-1336f606a9fb'),
('planteray_pxxo', '86e5452a-a9b9-456e-86f5-6e0efebbc35a'),
('pussers_british_navy', '33b3151c-e4e5-4ba9-9cd2-2f0a66cd42ae'),
('pussers_british_navy', '0d7a867f-0fe9-4472-9cb4-ac631c6798cc'),
('zacapa_centenario_xo', 'dbf62bd3-2e22-439d-89ff-9b426ae3d6cb'),
('zacapa_centenario_xo', '9a9e32ea-d30d-4ed7-9154-32d7a16752ae'),
('zacapa_solera_gran_reserva', 'f3d7cd98-da76-4baf-b2c7-9fb68365325c'),
('zacapa_solera_gran_reserva', '427b9ca4-2e0a-4651-ac14-837800013dbf'),
('santos_dumont_xo', '87bea6aa-507f-4f25-aa9e-d2f762f97102'),
('santos_dumont_xo', 'a875bff8-e5b0-4cf5-bc00-6b2e563d2b1a'),
('santos_dumont_xo', '600fca9c-4f5a-4526-bdb3-a63f83f53a9b'), -- B2: ABV null, samme flaske
('santos_dumont_xo_elixir', 'b34bda28-b6fd-4e10-a65f-d2f6591be5df'),
('santos_dumont_xo_elixir', '7a7ca2e8-222a-440e-8464-20c989d73423'),
('santos_dumont_xo_elixir', '9a16c5a9-0d78-40bf-bc99-f389e99b50bd'), -- B2: ABV null, samme flaske
('sbs_jamaica_2016', 'bbcd60f8-02a6-4798-b7f5-6274b4f1b62b'),
('sbs_jamaica_2016', 'bd99205a-15b2-4b35-9217-2dfaf63974f9'),
('sbs_origin_australia', '76828183-9d0e-4b26-8f79-54fbb90c3ab0'),
('sbs_origin_australia', '9346218b-c4b7-46e2-b46a-1314296f56d7'),
('smith_cross', '78af613b-6c1a-4ab3-be10-b3c15ecb9bdd'),
('smith_cross', '1c1c71bd-0573-4c6d-98fb-503780e657db'),
('terra_verde_twin_cask', '5a97643e-d745-4659-a34f-163fc2c8cac2'),
('terra_verde_twin_cask', '34a96b2e-f8dd-4410-aa7f-95b28bc8dc76'),
('trois_rivieres_ocean', 'c9811cea-f508-455e-9649-dfadb4be84f3'),
('trois_rivieres_ocean', '275e9526-78f2-46e4-ae5c-11247275b401'),
('veritas_white', '40ce5add-778e-40ca-8a98-c03f6ee7d43b'),
('veritas_white', '276f54fb-4f14-49b9-917b-1291fc4a95c1'),
('volbeat_seal_the_deal', '339ed255-feda-479e-bf35-87eefaa08a6c'),
('volbeat_seal_the_deal', '0740ae29-dca5-47c7-af41-e95bd4cbe723'),
('worthy_park_single_estate', '221c2544-6719-40ac-a5d3-cbe9b9713b7e'),
('worthy_park_single_estate', '96bea696-e379-4794-b127-7c7a7b8e1977');

-- Verifikation af klynger: alle medlemmer skal have samen ABV ±0.5
-- (kontrol: afvigere vises — må gerne være 0 rækker)
SELECT fc.c, p.name, p.volume_ml, p.abv
FROM fusion6_clusters fc
JOIN products p ON p.id = fc.m
WHERE p.abv IS NOT NULL
  AND EXISTS (SELECT 1 FROM products q
              JOIN fusion6_clusters f2 ON f2.m = q.id AND f2.c = fc.c
              WHERE q.abv IS NOT NULL
                AND abs(q.abv - p.abv) > 0.5);

-- Keeper pr. klynge: bedste datakvalitet, derefter mindste id
CREATE TEMP TABLE fusion6_keeper AS
SELECT c, (
  SELECT m FROM fusion6_clusters f2
  JOIN products p ON p.id = f2.m
  WHERE f2.c = fc.c
  ORDER BY (volume_ml IS NOT NULL) DESC, (abv IS NOT NULL) DESC,
           (image_url IS NOT NULL) DESC, m::text
  LIMIT 1
) AS keeper
FROM (SELECT DISTINCT c FROM fusion6_clusters) fc;

-- Rapport: klynger + keeper + medlemmer (kontroljournal)
SELECT k.c AS klynge, kp.name AS keeper_navn, kp.volume_ml, kp.abv,
       count(*) AS medlemmer,
       string_agg(p.name, ' | ' ORDER BY p.name) AS alle_navne
FROM fusion6_keeper k
JOIN products kp ON kp.id = k.keeper
JOIN fusion6_clusters fc ON fc.c = k.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
GROUP BY k.c, kp.name, kp.volume_ml, kp.abv
ORDER BY k.c;

-- Backfill: keeper udfylder NULL-volumen/ABV/billede fra medlemmer
UPDATE products kp
SET volume_ml = COALESCE(kp.volume_ml, m.vol),
    abv       = COALESCE(kp.abv, m.abv),
    image_url = COALESCE(kp.image_url, m.img)
FROM fusion6_keeper k
JOIN (SELECT fc.c,
             max(volume_ml) AS vol, max(abv) AS abv, max(image_url) AS img
      FROM fusion6_clusters fc JOIN products p ON p.id = fc.m
      GROUP BY fc.c) m ON m.c = k.c
WHERE kp.id = k.keeper;

-- ============ KONFLIKT-MODEL: pr. (keeper, butik) ét link ============
CREATE TEMP TABLE fusion6_konflikt AS
SELECT ml.id AS taber_link, kl.id AS keeper_link
FROM fusion6_clusters fc
JOIN fusion6_keeper k ON k.c = fc.c
JOIN products p ON p.id = fc.m AND p.id <> k.keeper
JOIN product_retailer_links ml ON ml.product_id = p.id
JOIN product_retailer_links kl ON kl.product_id = k.keeper
                             AND kl.retailer_id = ml.retailer_id;

UPDATE prices pr
SET link_id = kon.keeper_link
FROM fusion6_konflikt kon
WHERE pr.link_id = kon.taber_link
  AND NOT EXISTS (SELECT 1 FROM prices kp2
                  WHERE kp2.link_id = kon.keeper_link
                    AND kp2.scraped_at = pr.scraped_at);

DELETE FROM product_retailer_links l
USING fusion6_konflikt kon
WHERE l.id = kon.taber_link;

-- ============ FLYT RESTERENDE LINKS TIL KEEPER ============
UPDATE product_retailer_links l
SET product_id = k.keeper
FROM fusion6_clusters fc
JOIN fusion6_keeper k ON k.c = fc.c
WHERE l.product_id = fc.m
  AND l.product_id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links x
                  WHERE x.product_url = l.product_url
                    AND x.product_id <> l.product_id);

-- ============ SLET DE NU LINKLØSE TABERE ============
DELETE FROM products p
USING fusion6_clusters fc
JOIN fusion6_keeper k ON k.c = fc.c
WHERE p.id = fc.m
  AND p.id <> k.keeper
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- Kontrol: efter-tal + sundhed
SELECT
  (SELECT produkter FROM fusion6_pre) AS produkter_foer,
  (SELECT count(*) FROM products) AS produkter_efter,
  (SELECT links FROM fusion6_pre) AS links_foer,
  (SELECT count(*) FROM product_retailer_links) AS links_efter,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.id = l.product_id)) AS dovende_skal_vaere_0,
  (SELECT count(*) FROM fusion6_konflikt) AS konfliktlinks_afhandlet;

-- Kontrol 2: tilbageblevne tabere (URL-konflikt) — manuel review
SELECT p.id, p.name
FROM products p
JOIN fusion6_clusters fc ON fc.m = p.id
JOIN fusion6_keeper k ON k.c = fc.c
WHERE p.id <> k.keeper;

COMMIT;
