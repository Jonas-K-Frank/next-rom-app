-- ============================================================================
-- FUSIONSRUNDE 7 — manuel fusion (kørt efter NULL-volumen-kandidatsweep 2026-12-19)
-- Skabelon: fusion_round6_supplement2.sql (v2-konfliktmodel: ét link pr. klynge+butik)
-- Regler: eksplícitte UUID'er (aldrig ILIKE i flaske-tætte familier),
--         én (taber, butik)-flytning ad gangen (snapshot-reglen),
--         kontroloutput med merge-tal, taber-slugs hentes FØR sletning.
-- Kør i frisk Supabase-editor-tab. Husk: supabase-ui viser kun SIDSTE resultat —
-- kør kontrollisterne hver for sig efter COMMIT.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 0) Arbejdstabel: (keeper, taber)-par. Klynger med flere tabere har én række
--    pr. taber med samme keeper. TEMP-tabeller virker ikke på tværs af queries
--    i Supabase-editoren — derfor almindelig tabel + DROP til sidst.
-- ----------------------------------------------------------------------------
DROP TABLE IF EXISTS romkat_fusion7;
CREATE TABLE romkat_fusion7 (keeper uuid, taber uuid);

INSERT INTO romkat_fusion7 (keeper, taber) VALUES
-- Enkle par
('b068b242-9157-4092-ae08-96082495955c','13e046bb-340c-4128-929b-9e0245b1d694'), -- A.H. Riise Black Barrel Navy Spiced
('a3c21d3d-1945-40ad-9c48-1ed8eb91fe70','71a9eb79-6acc-48c0-9b1f-a0326fd6d3ab'), -- A.H. Riise Non Plus Ultra Very Rare
-- Admiral Rodney HMS Royal Oak: PARET ER FJERNET 2026-12-19 — keeperen 35afb2df
-- findes ikke længere i products (konstateret ved FK-fejl; kun taberen 60493856
-- findes). I stedet sættes volumen/ABV direkte på den overlevende række i trin 4
-- (data fra den slettede tvilling: 700 ml / 40%).
('dc43142d-361a-416e-a3f7-fe2c6c63320d','5d902d3f-c89c-4221-97d2-ff1f78a50b2f'), -- Bellamy's Reserve Belize 2007 15yo
('84d5280d-34e1-434a-a470-ce3e804f2bf2','def71934-af0c-4036-83a5-a688c242d845'), -- Clément Rhum Vieux Agricole XO
('1c41a1f2-6e36-4493-b6d1-a2b3f35cc3f8','5309e606-bd9d-4b85-bf07-57f0a08861b6'), -- CdI Latino 5 år
('955dd8eb-7bfe-4e00-aed7-f271d7191840','2139cc76-ab9a-469c-9ba1-34a49689e439'), -- Dos Maderas Luxus 10+5
('d3e207e4-419b-418d-986a-1c2befd2bf23','28a7cdd7-62e4-4f91-b506-e70b700727ec'), -- K&S Reserva (abv-backfill via trin 3)
('ff794412-e052-4e05-a835-2d347b1660ca','8fe6ba03-3438-4bb3-ac06-1e47bf98c76a'), -- RomDeluxe Panama 21 år
('e0ffe473-35ee-4da9-b472-b3c60936c8a5','4ea20bd9-32fc-4c1b-8f5c-3c91cf8dec72'), -- Cachaça Nega Fulo
('eae9cf78-57e0-4084-a249-dd10df25429b','7377a0fa-e62b-46cc-98d9-6f9a7616ab23'), -- Old St. Croix Non Plus Ultra
('a995abbc-1a81-486b-8df1-42caa6e534ee','54e2e991-6195-4647-b51c-24fc781d4650'), -- Plantation Australia 2007
('3507d727-aef3-4cec-8730-4f99483f6409','554460be-4f4f-4a0e-9331-ba3b914b59ff'), -- Planteray Belize 2008 Terravera
('337f05fb-217b-4f68-ad77-d6ca889c8e44','3f777dc2-cf4f-4bd9-bb8f-9543cab71613'), -- Planteray Grande Reserve Barbados
('cee96f04-ee13-4dd9-ae86-e3965332ac44','2f781501-cba2-4f17-97cc-923905e4ce12'), -- Planteray Mister Fogg Navy 55,7
('31754e8a-4cc9-49c6-985b-8becbb7f6d37','fad5ef85-805d-4f62-9908-1d8eb19c5c3d'), -- Port of Caribbean XO
('1278a1c0-4786-4183-a5f2-841e9b2b928b','104bad83-91da-4d0b-a585-54de18666224'), -- Pusser's Gunpowder Proof Spiced
('a76861d4-a176-4de2-a7fa-a45b35b08860','55bce98a-178c-4587-8591-8a0f514f8d22'), -- Quorhum Encanto 13
('cf80dd9a-d71d-4308-b0de-e13e2542ebcc','d3670a05-5946-4ad5-a704-5441bbc7d038'), -- Quorhum Fundador 30
('48d68bc5-91e1-4fe4-9da0-8e7c6f1a9751','7074fa69-a9d5-4425-8c23-bf2715bae3ea'), -- Quorhum Orígenes 24
('03f4a0b4-a736-45b9-a951-9d3823dd9b4b','987558a6-e067-456d-94bc-3acde702900e'), -- Quorhum Terra Nova 16
('d1811820-082b-43eb-8e59-908f6218216f','f84fddba-0bf1-4566-aee2-8c08eed79d81'), -- Rammstein Cognac Cask Finish
('1181b548-be2c-469f-8f38-1b33dcf640df','fba4914f-f6f6-46b0-a852-99bfb78d1184'), -- RomDeluxe Nicaragua 21 år
('d4dc663c-91ba-4128-973b-8afef4869839','e5a782b8-1d6d-4625-808e-4624d8a9a312'), -- Ron Alegro Seleccion de Familia XO
('e6447519-a209-4b23-8ea2-c084c685779a','117605d1-decf-4866-987b-b29efde7e98b'), -- Ron Cartavio Solera 12
('9bf3012f-a73b-425e-9785-2e6198197d6d','3f5d433d-7240-4e15-b227-2268145f6ed1'), -- Millonario 10th Aniversario
('1c2404a4-3528-47a8-98c1-ff5e08480762','e0ee2bd1-5969-4b66-b92d-44c1846e4445'), -- Patridom Elixir de Ron 32% 50cl
('363e30bb-d4d1-4a9e-af44-60db5a7f5d72','94a18501-c1d8-4471-8dfa-b680531fcc18'), -- Zacapa 23 Solera
('5926992b-cc8e-4093-bbef-79cf9f77c216','abd404c3-6088-4bce-89a9-e42d4c5418f3'), -- Zacapa Edicion Negra
('6c91b9d6-6bcc-44e9-af5b-e51509073c2c','a19626fc-6e13-4a08-b48f-46a2fadab423'), -- Zacapa Royal
('dbae672e-95ec-4969-8cac-069a5c97c78a','0d8d0e11-c4f9-4095-9f1c-364164acd9df'), -- Rum Nation Mauritius 6 Triple Cask
('8241dfed-260c-4b29-9f03-0c939a5d7399','c5b432ab-8d75-4d06-b089-3d4ed1adc6cb'), -- Rum Nation Panama 21 Black Decanter
('99900384-48f1-4c3f-8d2c-d18ea6dc2bc8','aed8cfb4-a7dc-45e6-b047-10c741d27d50'), -- Santos Dumont XO Palmira
('2f9d816a-d33b-46af-915f-4dddfe9632ab','27d6c861-84ae-4ed1-8142-b0c3aa0f9629'), -- SBS Origin Jamaica WPH
('9a63c1bb-b1b0-415c-88d4-b0e9a59b7e81','b7eac077-9d80-4c86-9c9c-db8c1f65fb63'), -- Wagemut PX Cask (abv-backfill via trin 3)
('38fe1a02-f887-497b-8e82-8afe50926859','221c2544-6719-40ac-a5d3-cbe9b9713b7e'), -- Worthy Park Single Estate Reserve
('9288d371-a9c4-4043-aa2e-5e70255280ea','99ebd6e3-54e1-493b-bc06-730ed6c2a897'), -- Patridom XO Cherry Wine Cask
('90f5d143-fbfc-4aff-a5f3-9055f09a52b8','4d404df0-eb43-4519-84d6-92f89cc87621'), -- Diplomatico Distillery Coll. No. 2 Barbet
('990e0b99-b6d3-43fe-bf5a-c19e08088d6e','ffa416b0-b6a8-45c8-b0ab-5dd6d7313b79'), -- Appleton 15 Black River
('13d316d7-28a5-48cf-b420-7c0eb0787042','979afae1-899b-4c02-a400-e596e983571a'), -- Hampden 1753
('9685f213-b689-443a-b06f-582d080c6d92','f311ad2c-b814-440a-90e1-1b631ccd388a'), -- Hampden PAGOS
('04aaa743-9c25-4d33-b80f-982fbefd8d01','bea4ad77-d311-49ef-a598-c7626c78d5ac'), -- Abuelo XV Tawny Port Cask 70cl
('73611e1b-a731-47d0-b996-014c5107a37a','d12e9306-5145-4e92-a214-e016daf4aa7a'), -- Volbeat Rum III
('b560a9a5-4c9e-4191-ac64-e911a780cd3e','cab2ce72-6996-431d-8975-a3d61c510dcc'), -- El Ron Prohibido Reserva 22
('6c319ae0-3580-42fc-8453-806f76c19e70','eeb3332d-7c52-469e-b96d-5c2637618a77'), -- Bellamy's Jamaica Clarendon 2007
('457717c7-4360-46e5-acc4-9c666a18f404','d17e667f-3e30-41cb-9537-9eca693e4d0b'), -- Infernal IPS 2
('a40e4135-3b7a-44a6-af35-0962a566c002','ceb0b998-ac5e-44ad-9614-fec0f21069ae'), -- Matusalem Gran Reserva 23
('725fb4fc-537c-4aca-9208-aef1ef71cc73','dd44c67e-c523-42af-b5f7-ce7d37edfb32'), -- Saint James XO
('967d1f3b-8bdd-463f-ab56-063b9e6802a6','f5f70f65-6380-4b10-a5c6-14f37e3d21a3'), -- Planteray ITP Ping 16
('8cab3c52-6390-4314-9d40-5351843bfd4e','1a0abeed-1383-43ad-9242-bf9d763f6149'), -- El Ron Prohibido 12 år
('3b7dca0b-c3cf-4a82-ac1b-89de02c45bfc','073b5985-6341-46cf-b687-7fb271737b15'), -- K&S Gran Reserva Superior
('191609a2-4794-4274-a2f0-00b971f23c96','47fdf75a-ce07-40c1-b44f-870b8091329e'), -- RomDeluxe Collectors No. 8
('ee06aaae-3429-46aa-bf92-b8e94b210e30','a80aea5b-5a91-44a4-a527-25c2e94bd3f1'), -- Bacardi Reserva Ocho 8 år
('9065eb7f-b723-446e-954e-feadabcbc81f','058f4d03-853c-4f1a-90fc-65b843ee9620'), -- Rum Nation Demerara Solera No. 14
('ebe8e97e-bc26-4542-8e5f-d7c208283983','4b5cfaf9-79f8-462a-bebb-f20cedaf43b4'), -- Velier Guyana 2004 Small Batch
('9b4dd8c0-4429-4d3d-881f-1317466f3e35','7520decd-b7c7-4aff-a7ba-6bc9e7abbfc8'), -- Abuelo XII Three Angels
('0a779411-a571-454b-8939-1978bffceec8','1f81d1b0-3b48-4441-9c54-9f501d80a237'), -- Ron Cristobal Santa Maria 2009
('bc999942-114c-4465-bc93-1c24e4eeed30','712e2ebb-8ee4-4f3c-9541-03a19c4c478f'), -- Providence Dunder & Syrup (godkendt Jonas 2026-12-19)
('c9b8d5de-4757-4b06-87a0-b4b91e5a424c','03ee91fa-66ca-4614-98bc-c40fa9acdb6d'), -- Hampden HLCF Gaveæske m/2 glas
('2c4bedbc-6cbe-483c-8cae-e4708e7dfe40','6d6de874-370a-42a3-b6b3-fc37dba977a4'), -- Millonario XO MAGNUM 1,5L (adskilt fra standard)
('d05e0088-d210-4334-8c37-4b6914ddc768','e0aae0d4-72ea-4502-a882-3e3558450d72'), -- Zafra Master Reserve 21 (volume-fiks i trin 4)
('fdb397db-9285-492d-8821-d534f956cba0','de2a0b31-bf99-4b05-b832-5fb684082cd2'), -- Cashcane Saloon Cask (godkendt Jonas 2026-12-19)
('1fb51de1-aba2-411e-a5a3-cf1e095fce6c','7813d402-1bff-4bcc-95f7-dda74ded4061'), -- Tres Hombres Ed. 19 La Isla Bonita (godkendt Jonas 2026-12-19; volume-fiks i trin 4: 1 liter!)
('2d9b5579-8c8b-4fc5-8415-54670ea9c88d','60cf3c8c-d776-4070-b889-43f2656084d2'), -- Abuelo XV Oloroso 70cl (godkendt Jonas 2026-12-19)
('7e2d1288-9704-4c44-b970-7a3095185d42','c2d6662b-ebfe-4200-a83a-a4e21b4bdb8f'), -- Diplomatico Single Vintage 2008 (begge 700 ml)
-- Klynger (flere tabere pr. keeper)
('9731dc1a-9aa9-40f0-b934-0bde81b03011','396a81f1-f538-4456-b7db-8677170ac6e2'), -- Abuelo Centuria 30 år (klynge 1/3)
('9731dc1a-9aa9-40f0-b934-0bde81b03011','21688c44-019d-4ee6-918c-51c44f75543d'), -- Abuelo Centuria 30 år (klynge 2/3)
('9731dc1a-9aa9-40f0-b934-0bde81b03011','ed0a3662-3058-4939-8f38-742ca314e248'), -- Abuelo Centuria 30 år (klynge 3/3)
('1b3a3b2f-22f2-4593-8182-aa4c0ee00403','38a4a4cf-1b02-4d68-931a-9640933af973'), -- K&S Gran Reserva (klynge 1/3)
('1b3a3b2f-22f2-4593-8182-aa4c0ee00403','45c1f501-0d70-4afe-9e26-939684a92d44'), -- K&S Gran Reserva (klynge 2/3)
('1b3a3b2f-22f2-4593-8182-aa4c0ee00403','715ac143-d9ca-4460-b59c-871d31c1e7d5'), -- K&S Gran Reserva (klynge 3/3)
('1925f921-cff9-4b82-a672-4b402ebdf5f9','56005a88-ce6e-427d-aaf7-c73f1e8a8752'), -- Navy Island XO Reserve (klynge 1/2)
('1925f921-cff9-4b82-a672-4b402ebdf5f9','732be846-67a2-42ba-a27a-55d93f799784'), -- Navy Island XO Reserve (klynge 2/2)
('6d2fee2f-dc3d-4826-bf20-463143d79126','83c2f3e8-2d5e-43e0-bad2-a19e7b19ac31'), -- Old St. Croix XO Tribute (klynge 1/2)
('6d2fee2f-dc3d-4826-bf20-463143d79126','553b6f4e-4d0c-4c54-b428-f7fd46cc7f9d'), -- Old St. Croix XO Tribute (klynge 2/2)
('0e595663-b695-4cc2-9851-2e633cccd143','3d3920d8-668e-4568-bcd2-158cf9def7d2'), -- Planteray Gran Anejo (klynge 1/2)
('0e595663-b695-4cc2-9851-2e633cccd143','63a943cb-f5c8-42ef-94bd-99ebc5b73ea1'), -- Planteray Gran Anejo (klynge 2/2)
('e3df84ed-913c-4256-b33f-a40af285326e','2b0c9993-e6e1-4556-9cd4-a5cddd697551'), -- Rammstein Sauternes Finish (klynge 1/2)
('e3df84ed-913c-4256-b33f-a40af285326e','fb19eabf-4d5d-4334-aef8-a9bd17e57c92'), -- Rammstein Sauternes Finish (klynge 2/2)
('ac04ba26-239b-4961-900d-bae25c27abe1','b99c3389-44e3-4386-bb0b-72b21f53eb52'), -- Diplomatico DC No. 1 Kettle (klynge 1/2)
('ac04ba26-239b-4961-900d-bae25c27abe1','50f455fe-4faa-4c66-a784-7a7daed6b2c9'), -- Diplomatico DC No. 1 Kettle (klynge 2/2)
('1e6abfd4-e484-4048-a695-119f2e469006','483eb933-2e2b-423e-8a45-322848b91210'), -- A.H. Riise Signature Master Blender (klynge 1/2)
('1e6abfd4-e484-4048-a695-119f2e469006','4ff9f140-a256-4c58-95ae-ad3863827d36'), -- A.H. Riise Signature Master Blender (klynge 2/2)
('933ee120-e543-4f72-a9e8-72dc5e2d902c','603eed61-9053-476d-a2a5-041922866777'), -- Ron Esclavo Miniature 5 cl (begge miniaturer; volume-fiks i trin 4)
('0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec','b9b068b0-60d5-49b8-a264-a404e4f47041'), -- Santiago de Cuba 12 år (klynge 1/2)
('0ec2ae94-87d2-4fe9-b58a-6f6330dcc6ec','4558ad70-3671-4423-9329-ab8f5a266013'); -- Santiago de Cuba 12 år (klynge 2/2)

-- ----------------------------------------------------------------------------
-- 1) Klyngens link-univers: ét kanonisk link pr. (klynge, butik).
--    Keeperens EGET link vinder; ellers laveste link-id. Overskydende links
--    får flyttet priser (scraped_at-dedupe) og slettes derefter — ÉT link ad
--    gangen (snapshot-reglen: flere flytninger i ét statement giver 23505).
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  grp RECORD;
  overflod RECORD;
  kanon uuid;
BEGIN
  FOR grp IN
    SELECT u.keeper, u.retailer_id, count(*) AS antal
    FROM (
      SELECT l.retailer_id, f.keeper
      FROM product_retailer_links l
      JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7
            UNION
            SELECT taber, keeper FROM romkat_fusion7) f
        ON f.produkt = l.product_id
    ) u
    GROUP BY u.keeper, u.retailer_id
    HAVING count(*) > 1
  LOOP
    -- kanonisk link: keeperens eget hvis muligt, ellers min(id::text)
    SELECT COALESCE(
             min(l.id::text) FILTER (WHERE l.product_id = grp.keeper),
             min(l.id::text)
           )::uuid
      INTO kanon
    FROM product_retailer_links l
    JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7
          UNION
          SELECT taber, keeper FROM romkat_fusion7) f
      ON f.produkt = l.product_id
    WHERE l.retailer_id = grp.retailer_id AND f.keeper = grp.keeper;

    FOR overflod IN
      SELECT l.id
      FROM product_retailer_links l
      JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7
            UNION
            SELECT taber, keeper FROM romkat_fusion7) f
        ON f.produkt = l.product_id
      WHERE l.retailer_id = grp.retailer_id
        AND f.keeper = grp.keeper
        AND l.id <> kanon
      ORDER BY l.id::text
    LOOP
      -- flyt priser til kanon (undgå samme-dags-dubletter)
      UPDATE prices pr
         SET link_id = kanon
       WHERE pr.link_id = overflod.id
         AND NOT EXISTS (SELECT 1 FROM prices p2
                          WHERE p2.link_id = kanon
                            AND p2.scraped_at = pr.scraped_at);
      -- resterende priser er per konstruktion samme-dags-dubletter
      DELETE FROM prices WHERE link_id = overflod.id;
      DELETE FROM product_retailer_links WHERE id = overflod.id;
    END LOOP;
  END LOOP;
END $$;

-- ----------------------------------------------------------------------------
-- 2) Flyt alle tilbageværende taber-links til keeper (nu sikkert: højst ét
--    link pr. (klynge, butik) efter trin 1)
-- ----------------------------------------------------------------------------
UPDATE product_retailer_links l
   SET product_id = f.keeper
  FROM romkat_fusion7 f
 WHERE l.product_id = f.taber;

-- ----------------------------------------------------------------------------
-- 3) Backfill: keeperens NULL-felter fyldes fra tabernes data
--    (volume/abv/billede; kanoniske navne og eksisterende værdier røres ikke)
-- ----------------------------------------------------------------------------
UPDATE products k
   SET volume_ml = COALESCE(k.volume_ml,
           (SELECT max(t.volume_ml) FROM products t
             JOIN romkat_fusion7 f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.volume_ml IS NOT NULL)),
       abv = COALESCE(k.abv,
           (SELECT max(t.abv) FROM products t
             JOIN romkat_fusion7 f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.abv IS NOT NULL)),
       image_url = COALESCE(k.image_url,
           (SELECT t.image_url FROM products t
             JOIN romkat_fusion7 f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.image_url IS NOT NULL
             ORDER BY t.id LIMIT 1))
 WHERE k.id IN (SELECT keeper FROM romkat_fusion7);

-- ----------------------------------------------------------------------------
-- 4) Eksplicitte volume-fikse (parser-fejl — IKKE NULL-backfill)
-- ----------------------------------------------------------------------------
UPDATE products SET volume_ml = 1000  WHERE id = '1fb51de1-aba2-411e-a5a3-cf1e095fce6c'; -- Tres Hombres Ed. 19: 1 liter (Kokkens' produktbeskrivelse)
UPDATE products SET volume_ml = 700   WHERE id = 'd05e0088-d210-4334-8c37-4b6914ddc768'; -- Zafra Master Reserve 21: 210000 ml var parser-fejl — VERIFICÉR mod butiksside
UPDATE products SET volume_ml = 50    WHERE id = '933ee120-e543-4f72-a9e8-72dc5e2d902c'; -- Ron Esclavo Miniature 5 cl
UPDATE products SET volume_ml = 700, abv = 40 WHERE id = '60493856-29d9-4f64-92a0-8033d489ca8b'; -- Admiral Rodney HMS Royal Oak: overlevende tvilling efter slettet keeper (700 ml/40% fra den slettede række)
UPDATE products SET volume_ml = 1000  WHERE id = 'b9ff0c19-d009-42ef-bed8-d72a5120864f'; -- Stroh 80% Original "1 liter" (ikke del af fusion — selvstændig fiks)

-- ----------------------------------------------------------------------------
-- 5) HENT TABER-SLUGS FØR SLETNING (til 301-redirects i next.config.ts —
--    reglen fra 2026-12-14). KOPIÉR RESULTATET og gem det, før du fortsætter!
--    NB: supabase-ui viser kun sidste resultat — kør denne som sidste query
--    FØR COMMIT, eller separat lige efter trin 0.
-- ----------------------------------------------------------------------------
-- SELECT t.slug AS taber_slug, k.slug AS keeper_slug, k.name
--   FROM romkat_fusion7 f
--   JOIN products t ON t.id = f.taber
--   JOIN products k ON k.id = f.keeper
--  ORDER BY k.name;

-- ----------------------------------------------------------------------------
-- 6) Slet taber-produkter (links og priser er allerede flyttet/slettet)
-- ----------------------------------------------------------------------------
DELETE FROM products WHERE id IN (SELECT taber FROM romkat_fusion7);

-- ----------------------------------------------------------------------------
-- 7) Sletninger: multi-flaske + sample (kaskade prices -> links -> products)
--    Abuelo Finish Collection Three Pack 3x20cl (multi-flaske) + Volbeat SAMPLE 3 cl
-- ----------------------------------------------------------------------------
DELETE FROM prices WHERE link_id IN (SELECT id FROM product_retailer_links WHERE product_id IN (
  '1218ecca-ff2e-492e-bdbc-d6f2dbd74d0c',
  '56e696b1-99ed-4c28-b3b0-d36bcd373ecb',
  '89130e35-12bc-4a6f-8ac0-5743fa736e0c'));
DELETE FROM product_retailer_links WHERE product_id IN (
  '1218ecca-ff2e-492e-bdbc-d6f2dbd74d0c',
  '56e696b1-99ed-4c28-b3b0-d36bcd373ecb',
  '89130e35-12bc-4a6f-8ac0-5743fa736e0c');
DELETE FROM products WHERE id IN (
  '1218ecca-ff2e-492e-bdbc-d6f2dbd74d0c',
  '56e696b1-99ed-4c28-b3b0-d36bcd373ecb',
  '89130e35-12bc-4a6f-8ac0-5743fa736e0c');

-- ----------------------------------------------------------------------------
-- 8) VALGFØRT men anbefalet (levereglen 2026-12-13): keeperens AI-beskrivelse
--    ryddes til NULL efter fusion, hvorefter pipelinen køres:
--    npm run generate:descriptions  (beskrivelser skal genereres FRA DE NYE
--    kilder, ikke beholdes fra den gamle produktkontekst).
--    AKTIVÉR KUN hvis du er klar til at køre pipelinen bagefter!
-- ----------------------------------------------------------------------------
-- UPDATE products SET description = NULL, description_source = NULL, description_generated = NULL
--  WHERE id IN (SELECT keeper FROM romkat_fusion7);

COMMIT;

-- ============================================================================
-- KONTROLLER (kør HVER FOR SIG i hver sin query, efter COMMIT)
-- ============================================================================

-- K1: fusioner talt: forvent 86 rækker / 66 keepere
-- SELECT count(*) AS taber_ryddet FROM romkat_fusion7;

-- K2: dovende links (links uden priser — skal være 0)
-- SELECT count(*) FROM product_retailer_links l
--  WHERE NOT EXISTS (SELECT 1 FROM prices p WHERE p.link_id = l.id);

-- K3: forældreløse produkter (produkter uden links — forvent kun kendte gamle)
-- SELECT count(*) FROM products p
--  WHERE NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = p.id);

-- K4: 0-volumen-hygiejne (skal være 0 rækker)
-- SELECT count(*) FROM products WHERE volume_ml = 0;

-- K5: samle tal (produkt-/link-totaler til vidensbasen)
-- SELECT (SELECT count(*) FROM products) AS produkter,
--        (SELECT count(*) FROM product_retailer_links) AS links;

-- K6: tvær-butiks-produkter (forvent stigning fra 229)
-- SELECT count(*) FROM (
--   SELECT l.product_id FROM product_retailer_links l
--   GROUP BY l.product_id HAVING count(DISTINCT l.retailer_id) > 1) x;

-- K7: slug-redirect-mapping (hvis den ikke blev kørt før sletning: kør nu —
--     taber-slugs er væk; brug i stedet GSC's 404-rapport efter næste crawl)
-- (se trin 5)

-- Oprydning: arbejdstabel
-- DROP TABLE IF EXISTS romkat_fusion7;
