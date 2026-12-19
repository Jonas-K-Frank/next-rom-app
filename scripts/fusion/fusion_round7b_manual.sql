-- FUSIONSRUNDE 7b (Kj&S-trgm-sweep) — 2026-12-19
-- 16 klynger / 30 tabere. KjS-produkter som keepere (fuldstændig volumen/ABV-data
-- efter kjs_pdp_repair_20261213). Slug-mapping gemt FØR sletning i
-- fusion_round7b_redirects.md (46 rækker verficeret = 30 tabere + 16 keepere).
-- Tvivlsafgørelser (Jonas 2026-12-19): Espero Tin Box/Gavedåse = fusion (screenshot:
-- én flaske i æske); Diplomatico RE gaverør = fusion (Supervin-PDP: "1 fl. pr. stk.");
-- Gosling's Black Seal sampak = SEPARAT (flaske + 4 ginger beer-dåser, kit-præcedens);
-- Ypioca Prata Reserva FL 70 = fusion (Barlife-PDP: Prata/Silver/Ulagret).
-- Planteray-gaveæske (08ec14a1) bevidst udenfor runden — tilhører runde 6-klynge.

BEGIN;

DROP TABLE IF EXISTS romkat_fusion7b;
CREATE TABLE romkat_fusion7b (keeper uuid, taber uuid);

INSERT INTO romkat_fusion7b (keeper, taber) VALUES
('f7edd29d-9f90-4b4b-acee-1c010cf4f402','4a514166-662e-48bb-aefd-0f16c9151861'),
('f7edd29d-9f90-4b4b-acee-1c010cf4f402','55206add-1c9c-4eba-82f0-c125b8f5a917'),
('e6a7973d-40d4-4b64-98a1-b0cd0cdb20d8','01dc2d2a-6fea-4eb9-b0b9-0b59f1376955'),
('e9c34227-9a5a-4b2a-9416-eda82bcb53e7','427b9ca4-2e0a-4651-ac14-837800013dbf'),
('e9c34227-9a5a-4b2a-9416-eda82bcb53e7','26d83be8-f3bb-4a9d-9a21-50a5c097b004'),
('e9c34227-9a5a-4b2a-9416-eda82bcb53e7','fe1229a0-6010-4c1f-bb21-f9cff51aa220'),
('ff1f3b34-027e-4e38-9c4e-873c75b41c6b','cba73a08-d702-4aca-902f-9e23a4d11f55'),
('ff1f3b34-027e-4e38-9c4e-873c75b41c6b','a58c7e8f-9f1d-4d30-9908-2ae57eb95785'),
('ff1f3b34-027e-4e38-9c4e-873c75b41c6b','be2608b8-643d-44cd-897f-4f90258ef3da'),
('ff1f3b34-027e-4e38-9c4e-873c75b41c6b','c30c42b0-c167-4710-9eda-b4938a6088b1'),
('782e8f84-6a6b-4b24-a588-27e717bba3e6','2731f8a9-f542-4d08-bde8-ad0d5c62f686'),
('782e8f84-6a6b-4b24-a588-27e717bba3e6','95733968-5a98-41c2-9541-12c0e459110e'),
('782e8f84-6a6b-4b24-a588-27e717bba3e6','4276f55c-ac17-4004-852b-4c0b6d557acd'),
('0f70caa5-560e-49d6-9cd6-84b8f7da4857','f430de4f-330a-42c6-9515-547c9f5c8096'),
('0f70caa5-560e-49d6-9cd6-84b8f7da4857','ec1205bd-c338-4cd3-bc71-1aa129290178'),
('f1c60b17-c761-4721-8f3c-0b1d57db26b5','315f8b02-506f-4566-95e2-f9193030a55e'),
('f1c60b17-c761-4721-8f3c-0b1d57db26b5','ed79eb19-db74-4b0b-875c-52a7e0b6b632'),
('c0dca2d9-c2ab-4100-9600-5f188d24c29c','09fc04b6-576f-4ab7-8027-c23a76ce71b8'),
('c0dca2d9-c2ab-4100-9600-5f188d24c29c','315818cb-b93d-48bf-a7db-ebde13843084'),
('c45c4cda-2897-4b7b-87ab-51fafffb0b01','53a33044-0327-45f0-ad74-b3322e030294'),
('c45c4cda-2897-4b7b-87ab-51fafffb0b01','d5e8bd0e-6c37-43b6-b766-bc2fd40d4872'),
('a0797e2d-36c6-408e-93be-76fdfa070367','7ead95e1-5d0e-4b39-972c-db152b4f881e'),
('a0797e2d-36c6-408e-93be-76fdfa070367','0c4f4ad3-3306-41db-9a6e-3fa4be15951a'),
('2a8d84ac-4f7d-4909-8b71-8a8743661a90','363440be-31cf-4a66-a9dd-c567781afdac'),
('2374656a-fab7-430f-b452-8b2feb7154a8','661d7df7-d788-4422-b481-053d6a6bffe8'),
('ae5e04d7-48a4-4346-86bc-2b43ead07b3b','363c63ed-e7b2-482b-9f52-1c57aa1d299d'),
('acffa839-99b7-4b28-b375-9e42aaab5f0e','66056c93-09d1-4deb-984f-adfe98461171'),
('acffa839-99b7-4b28-b375-9e42aaab5f0e','79d5b74b-ca73-478e-89a1-5e23df8f3232'),
('76c2ad69-5b3f-409b-8bcb-4124c2034a2e','3341caf5-a78a-4d55-a73f-4af37c4569ab'),
('9d12b9a6-adb9-4f08-8cce-5052ef4831fb','ffc0e988-5259-4e7b-8f4e-e44f1d84bb03');

DO $$
DECLARE
  grp RECORD;
  overflod RECORD;
  kanon uuid;
BEGIN
  FOR grp IN
    SELECT u.keeper, u.retailer_id
    FROM (
      SELECT l.retailer_id, f.keeper
      FROM product_retailer_links l
      JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7b
            UNION
            SELECT taber, keeper FROM romkat_fusion7b) f
        ON f.produkt = l.product_id
    ) u
    GROUP BY u.keeper, u.retailer_id
    HAVING count(*) > 1
  LOOP
    SELECT COALESCE(
             min(l.id::text) FILTER (WHERE l.product_id = grp.keeper),
             min(l.id::text)
           )::uuid
      INTO kanon
    FROM product_retailer_links l
    JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7b
          UNION
          SELECT taber, keeper FROM romkat_fusion7b) f
      ON f.produkt = l.product_id
    WHERE l.retailer_id = grp.retailer_id AND f.keeper = grp.keeper;

    FOR overflod IN
      SELECT l.id
      FROM product_retailer_links l
      JOIN (SELECT keeper AS produkt, keeper FROM romkat_fusion7b
            UNION
            SELECT taber, keeper FROM romkat_fusion7b) f
        ON f.produkt = l.product_id
      WHERE l.retailer_id = grp.retailer_id
        AND f.keeper = grp.keeper
        AND l.id <> kanon
      ORDER BY l.id::text
    LOOP
      UPDATE prices pr
         SET link_id = kanon
       WHERE pr.link_id = overflod.id
         AND NOT EXISTS (SELECT 1 FROM prices p2
                          WHERE p2.link_id = kanon
                            AND p2.scraped_at = pr.scraped_at);
      DELETE FROM prices WHERE link_id = overflod.id;
      DELETE FROM product_retailer_links WHERE id = overflod.id;
    END LOOP;
  END LOOP;
END $$;

UPDATE product_retailer_links l
   SET product_id = f.keeper
  FROM romkat_fusion7b f
 WHERE l.product_id = f.taber;

UPDATE products k
   SET volume_ml = COALESCE(k.volume_ml,
           (SELECT max(t.volume_ml) FROM products t
             JOIN romkat_fusion7b f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.volume_ml IS NOT NULL)),
       abv = COALESCE(k.abv,
           (SELECT max(t.abv) FROM products t
             JOIN romkat_fusion7b f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.abv IS NOT NULL)),
       image_url = COALESCE(k.image_url,
           (SELECT t.image_url FROM products t
             JOIN romkat_fusion7b f ON t.id = f.taber
             WHERE f.keeper = k.id AND t.image_url IS NOT NULL
             ORDER BY t.id LIMIT 1))
 WHERE k.id IN (SELECT keeper FROM romkat_fusion7b);

DELETE FROM products WHERE id IN (SELECT taber FROM romkat_fusion7b);

COMMIT;

-- KONTROLLER (kør hver for sig i separate tabs):
-- K1: SELECT count(*) AS antal_par, count(DISTINCT keeper) AS antal_keepere FROM romkat_fusion7b;  -- 30 / 16
-- K2: SELECT count(*) FROM product_retailer_links l LEFT JOIN products p ON p.id=l.product_id WHERE p.id IS NULL;  -- 0
-- K3: forældreløse: SELECT p.id,p.normalized_name FROM products p LEFT JOIN product_retailer_links l ON l.product_id=p.id WHERE l.id IS NULL;  -- forvent de kendte 24, ingen nye
-- K4: SELECT count(*) FROM products WHERE volume_ml = 0;  -- 0
-- K5: SELECT (SELECT count(*) FROM products) AS produkter, (SELECT count(*) FROM product_retailer_links) AS links;  -- 3623 / ~4300
-- K6: tværbutiks: forvent stigning fra 381
-- Sidst: DROP TABLE IF EXISTS romkat_fusion7b;
