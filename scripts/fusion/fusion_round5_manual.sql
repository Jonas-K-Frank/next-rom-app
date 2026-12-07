-- ============================================================
-- FUSIONSRUNDE 5 (manuel, KOMPLET: Liste A + Liste B) — 2026-12-07
-- Eksplicit godkendte par. Kør i transaktion. Kontroloutput til sidst.
-- Princip: VED TVIVL INGEN FUSION.
-- Efter scriptet: 4 ABV-fejl rettes (se ABV-FIKS nederst).
-- ============================================================

BEGIN;

CREATE TEMP TABLE fusion5_pairs (taber uuid, keeper uuid);
INSERT INTO fusion5_pairs (taber, keeper) VALUES
-- ===== El Dorado =====
('15efa8dc-e548-4780-a262-f4c5f84126b1','30833a53-89ff-49f5-a412-954b5cb92e81'), -- Versailles 2002
('d143989c-745b-45b6-bcf5-b9ad34d3a898','8e6c2cd4-94d7-4581-a910-6c6bc8be5e42'), -- Enmore 1993
('e1ffbe7a-bf73-4a84-bc88-43946779152d','80ec825b-eadb-4284-bd15-e81defdbf8a5'), -- 12 år
('30d3d52e-bbfd-4320-a18b-11f1f7559446','80ec825b-eadb-4284-bd15-e81defdbf8a5'),
('18c99c8f-6cd8-4dc5-9505-692988169b2b','80ec825b-eadb-4284-bd15-e81defdbf8a5'),
('80f20c26-6206-463e-8f6d-39b2b1a36734','5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'), -- 15 år
('d76e9fde-1c9f-4bcd-ad7f-fcb0f94a4c2e','5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'),
('0ea2ed96-1826-4fa5-8a1a-92c86f6c9ac0','5aa25ffe-4f64-4419-ab24-a2be9e69ad3e'),
('327bea5c-40cc-4b51-83b5-87c074f312c7','13636367-2598-48e7-9ae9-13a28be8391e'), -- 21 år
('725b3bb3-b955-4091-bafb-754dc4917b2d','13636367-2598-48e7-9ae9-13a28be8391e'),
('f5bcc677-759a-4f0b-97f2-34b1aedc47a4','8cf16ba0-b97d-424d-a493-8be4843062de'), -- 3 YO White
-- ===== Silver Seal =====
('5c29006a-5260-4ab4-8de0-4cd47b9db6bb','18b338fc-ea5f-48c2-b4c3-77bd14106286'),
-- ===== Ron Millonario =====
('6308db76-233e-4429-a923-3d217ece900f','cdd86043-a550-4709-8538-226459611ad7'), -- 15
('a60d695a-a0a5-4551-b47b-1933095a10e2','cdd86043-a550-4709-8538-226459611ad7'),
('bd4d99d8-3791-4a07-aef4-0792d1230d77','cdd86043-a550-4709-8538-226459611ad7'),
('19abb023-afd3-4905-8d6f-11697eb1791d','cdd86043-a550-4709-8538-226459611ad7'),
('25dc4d00-ac5c-4b2e-8acd-10d5d1490f28','cdd86043-a550-4709-8538-226459611ad7'),
('07864caf-3652-4afa-9870-8caa0f79ab88','9bf3012f-a73b-425e-9785-2e6198197d6d'), -- 10 Aniversario
('633eec85-53b8-4e1c-a271-f7ac3e2d73d3','9bf3012f-a73b-425e-9785-2e6198197d6d'),
('0ee0d59e-488e-4ab8-a652-fb793401217f','9bf3012f-a73b-425e-9785-2e6198197d6d'),
('d9032f10-476d-430a-8af3-08b94d86aab2','9bf3012f-a73b-425e-9785-2e6198197d6d'),
('96531dfd-2414-4317-977e-d614759197b2','9bf3012f-a73b-425e-9785-2e6198197d6d'),
('8135ead0-da20-49b9-9a9c-141f033db8e8','4727637d-3674-4390-a72b-ddc5f0b9f4ef'), -- XO Reserva Especial
('de7af9f3-c653-4701-ae85-132f7d9bb742','5860a76a-2afb-4ed2-a2af-c97aa9b53577'), -- XO Solera Reserva
-- ===== Brugal =====
('43f6e7ea-d2b5-4a67-a4a1-deae40bf6d14','d71b4689-0d1c-4496-8c24-49e6593d1a18'), -- 1888 (5 varianter)
('dc32a79e-36a9-49e4-ac1f-02234726aae1','d71b4689-0d1c-4496-8c24-49e6593d1a18'),
('3bd67cad-53ce-41ac-959b-c5a608b0be3a','d71b4689-0d1c-4496-8c24-49e6593d1a18'),
('3b546da6-02fc-4e75-95e8-d18b58b8f6f4','d71b4689-0d1c-4496-8c24-49e6593d1a18'),
('b5fff33f-b68c-492d-b7b9-b6f6e43bbe8a','ddd88035-77c0-4bd5-bacf-4ca4741410c4'), -- Maestro Reserva
-- ===== Quorhum =====
('7e64a549-7e1d-4f47-88da-b952c696c122','28b535c8-269f-46e3-8766-ed56619a282b'), -- Port Cask 50cl
('eea9d21d-c970-4e19-8250-a1b53cc96523','4c5a1388-6973-43b3-a545-fb1e8d3ef0b4'), -- 30 Aniversario
('11555e02-8afb-4b5b-8edc-ec10edc048e7','3fe2bf70-9450-4a24-a9ea-20c3448dfadb'), -- Encanto
('31584684-767a-40af-9442-95868504f900','2c87df2d-2244-4a45-9a2d-2967e87343eb'), -- Origenes
('56e823c3-36c1-41b3-9a8a-911ce261628b','d29d2435-63d2-4491-9f7d-b4fc3d6d8227'), -- Terra Nova
-- ===== Cristobal =====
('2e20ec94-ef57-47a3-8719-ae7350551a5f','39be8003-ccd9-4c45-b3ee-5ed00c60e88e'), -- Pinta
('b3527357-48d1-42f7-b66a-ce86e06f6ea1','fbed4daf-3a11-4668-93c2-252c9f2d50d6'), -- Nina
-- ===== Appleton =====
('2c4fb0bb-4319-4be3-902f-4b450383331c','9458266a-7d6a-4457-82ed-8bc6e4ae18ce'), -- 8 Reserve Blend
('480be2a4-2613-4538-8485-099a444d9cb6','9458266a-7d6a-4457-82ed-8bc6e4ae18ce'),
('d9a39598-9a38-45fa-ab95-e28582ac301f','9458266a-7d6a-4457-82ed-8bc6e4ae18ce'),
('bc2dfc2e-81a7-4e3a-8e2f-998363d1069b','bba2b57f-dbf4-4a73-bdff-b68b8e3fc093'), -- Signature Blend
('3db9d0dc-cc3b-4e1c-ad83-b2278993777e','bba2b57f-dbf4-4a73-bdff-b68b8e3fc093'),
('da8651c9-1ec3-49fa-b1dc-aaa18e668f9c','bba2b57f-dbf4-4a73-bdff-b68b8e3fc093'),
('65b7a223-9ca7-4c73-bb03-cacac87ecd9f','b2d484a4-0e08-4932-aa4c-5d844a5c429a'), -- 21 YO
-- ===== Abuelo =====
('bf99d036-c142-422c-a5b8-0c5f0292065d','2c62f31c-59a4-46ad-b0a0-dfd122c202e7'), -- 12 Gran Reserva
('1cbd4472-3db0-4c95-84e4-400334645f01','2c62f31c-59a4-46ad-b0a0-dfd122c202e7'),
('7b23f59e-eb51-4e46-89d4-c345e58b2822','2c62f31c-59a4-46ad-b0a0-dfd122c202e7'),
('ab92ce48-8e9b-4e40-895b-7705d551977e','ea11f627-2a3d-4644-af37-90891e4d799a'), -- 5 Reserva Especial
('3d81e69f-520c-4b8c-b774-f6b99c1c9dbf','edea6c80-0679-4eb1-8869-12dbe3b2510b'), -- XV Oloroso
('68eb0845-5d6a-4e0c-af86-9206dacb0ea2','edea6c80-0679-4eb1-8869-12dbe3b2510b'),
('403c579b-36da-456f-9aa2-3fab9bde5363','667ff0ca-ce4c-4272-9665-9bfee59932fd'), -- XV Napoleon
('f2c6893b-64ed-44f2-87c4-895a926b5c17','9b4dd8c0-4429-4d3d-881f-1317466f3e35'), -- XII Three Angels (ABV-fiks nedenfor)
-- ===== Ron Zacapa =====
('7679fd8b-628c-4270-865e-a7ed7a292b99','05f1a611-18f7-470e-a7fd-bdfcd62201f6'), -- La Armonia
('abe26580-7111-419e-a227-bfcb4ef8b6cf','05f1a611-18f7-470e-a7fd-bdfcd62201f6'),
('aae816c1-0db1-4fb7-9400-9af4feb92265','05f1a611-18f7-470e-a7fd-bdfcd62201f6'),
('197629e5-295d-4e71-a6e8-f375927247f2','427b9ca4-2e0a-4651-ac14-837800013dbf'), -- 23 Centenario (5 varianter)
('f1f31037-5eaa-49d5-9508-832b493fd29d','427b9ca4-2e0a-4651-ac14-837800013dbf'),
('0786029c-255d-4d44-a38e-8ab09035a182','427b9ca4-2e0a-4651-ac14-837800013dbf'),
('bae647e6-e386-4285-864f-67ba1df392f0','427b9ca4-2e0a-4651-ac14-837800013dbf'),
('247c3723-1e9e-41c4-9e38-ac6ecb17b5ce','47e08185-2aef-42cd-a432-f8f02755b86b'), -- Centenario XO
('2479a380-960f-4d6d-913f-e8fa799b2868','abd404c3-6088-4bce-89a9-e42d4c5418f3'), -- Edicion Negra
-- ===== Havana Club =====
('8f51713b-4e71-4b4f-9b91-670f90e46f19','363440be-31cf-4a66-a9dd-c567781afdac'), -- Seleccion de Maestros
('5725044a-2ffc-4775-921e-d7880514f639','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'), -- Anejo 7 (7 varianter)
('6bbafaeb-b91e-450e-a3f1-13ae9d157624','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('2634df2b-cef4-40ce-9ef8-b4813ae91167','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('40f837aa-7d22-4724-b5c9-acd1746e5434','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('e02524c8-b176-4d1d-960d-75935ff7059d','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('9efa304c-4b48-4228-b376-3d0190a60700','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('7e1340a7-b7c1-41bd-9f78-50b1f0adcb13','5663c04d-5cd8-49db-8ce4-6665b2c7ee33'),
('13331313-b11b-4ca4-a818-79a007ebc122','19554455-1207-4500-9f35-a1e0122294ef'), -- Anejo 3 (70cl)
('4f6d33cf-5cdd-4310-b2fd-a4be84371002','19554455-1207-4500-9f35-a1e0122294ef'),
('2adc7a3d-fdd3-4ba3-b4a3-a7f3c3626188','19554455-1207-4500-9f35-a1e0122294ef'),
('e614ce14-5a61-4729-83c0-ecbf9ad64336','88025e7e-1085-45bf-b3cd-118cfdc796c3'), -- Anejo 3 miniature (FL 5 = 50cl)
('d5713859-fedd-4dae-acc4-5352eda17876','411a7d63-1aab-481f-bc93-d62c42df7210'), -- Anejo 7 3-liter (FL 300)
('698b3a17-d2d6-41ab-b7d5-daba9ae2c00c','0cb46af3-5e7b-4d86-8edd-94038ad9f9c5'), -- 15 år
('194d34dd-8594-4215-b722-1eeccd92ce5a','b9980771-7c00-4a9e-8a73-d75f05e35c4e'), -- Anejo Especial (4 varianter)
('b3961078-06f0-4101-a857-b0d6e4babe85','b9980771-7c00-4a9e-8a73-d75f05e35c4e'),
('3714f425-3abc-40d1-a68f-f91a17adff9a','b9980771-7c00-4a9e-8a73-d75f05e35c4e'),
('9eeaebb6-09ab-4178-9133-45ec1bc744af','b9980771-7c00-4a9e-8a73-d75f05e35c4e'),
-- ===== Hampden =====
('d5989b18-c1bc-4130-8698-948a179fa710','b1b811b5-3d08-442e-9837-f9bffebc1eb0'), -- 8 års
('f1958708-84d4-469b-a0f8-0e6ab19a25b7','b1b811b5-3d08-442e-9837-f9bffebc1eb0'),
('b0c151b8-d8eb-4c49-960e-11407515cbd7','4b67cf52-3a86-4661-81bd-5aae6ca5d87e'), -- Fresh
('c537f669-bee2-4adb-8161-d11a2889d959','acb89b1b-e64a-43d5-b0c0-fdc7981ddea7'), -- Fire
-- ===== Compañero =====
('a05e59c4-6071-414e-9a2e-c9882938f02c','397c6e48-2cdc-4c8b-a882-cd193eb5e206'), -- Extra Anejo 54%
('ea68633e-b222-45ec-b2c3-64b206f9dc22','72e72d6b-d773-456c-9881-708965d151f6'), -- Coconut
('59dceb91-cadc-4e71-9742-58d572e200ec','afb6dca0-d267-4d9d-9ec0-c659e4384b21'), -- Elixir Extra
('007786d3-4d99-4bba-b53b-a5f648729040','b4d54c3d-9e9c-4e21-a87d-8cc0cd03992f'), -- Elixir Extra Limited
('deef4078-63ed-4e82-b7de-6c8451171a6c','24b936ab-972d-470c-9240-c523bd7a80df'), -- Elixir Orange
('8d0b087e-c932-4583-9b0a-b76b5ee59f62','8580f912-461f-43b4-b68b-daf4a1d0d6a2'), -- Gran Reserva FL
('ef87fe7f-0abd-4ba7-832a-39b8e346ba03','569f6d86-ce2f-4fdf-8867-1e1937b7ec06'), -- Panama Extra Anejo
-- ===== Rum Nation =====
('b2fd192c-2f2e-4799-a826-e7dfb68177d0','817c401f-2256-4358-b364-17938d1887d9'), -- Panama 21 Black Decanter
('16e2282b-0bd2-42cc-b86b-5eec040bf2c0','4e187c9e-ed32-49b9-a5e8-a51c5451ad80'), -- British Guyana 2020
('26d2fcf0-6ddb-4fb1-851a-b8a6db25c30b','ca51e001-0384-4bca-b0a4-53c2830f6018'), -- British Guyana 7 år
('384823d8-d521-454e-ba36-1477e4974af8','664945eb-8683-466b-a8f5-c0ca314cf075'), -- Demerara Solera 14
('71e70b47-2f8e-4059-8c88-f9c49de3ac55','f4f41cfa-fd9f-4252-8fb5-396c7c865176'), -- Dominicana 8 års
('9155709d-129a-424d-9ff0-37cd28a65289','a5ee7b80-41b6-4098-8c69-f0866bb75cd2'), -- Guatemala Gran Reserva
('3b5629ee-1ba8-4dfc-bcb1-ecae24e18f8c','fc22decd-3174-4f19-96a8-3891d1186b90'), -- Guatemala XO 20th
('15a9c3fe-ea51-4f8e-9e21-e90f0c134486','6b9e6d41-8ca0-4aff-a930-d59ed5a39a64'), -- Meticho Chocolate & Toffee
('36158e6b-6315-4d19-acef-fff9638950d6','38e4bb70-49e6-446d-85a6-5edc359053a3'), -- Meticho Citrus
('05a1a08d-d8c8-4236-8586-d88a8efffaf2','28f9711e-79ba-4b1e-8750-6cca5c5b3e2c'), -- Meticho Coconut
('5b116e0a-6466-422b-a281-a3ddada5f0d0','c231bef5-36b0-4735-9039-69e68988b320'), -- Panama 10 YO FL 70
('06b2566f-e21c-43ec-8b57-f96db1143740','273b6457-f1ad-4b27-8572-84b894cb2757'), -- Peruano 8 YO
-- ===== Stroh 80 =====
('a504eab4-0c3b-43c6-b606-3fc154419ce9','6e3bf311-94a9-408b-b8a4-396707fd49a7'),
('5ccf78de-4a93-4bf3-a78e-d2c09da36f98','6e3bf311-94a9-408b-b8a4-396707fd49a7'),
('3cb9f52b-a849-42ac-9ce2-2d41ba954005','6e3bf311-94a9-408b-b8a4-396707fd49a7'),
-- ===== Barceló =====
('21702433-b5f3-4011-97d6-8eab754f37d4','64534108-af44-44c8-9a94-400fbae7c5b4'), -- Imperial (4 varianter)
('d1878341-22e7-4732-8880-7eaa1cccfb60','64534108-af44-44c8-9a94-400fbae7c5b4'),
('c0798234-7617-4662-9c5b-378d2c0f47db','64534108-af44-44c8-9a94-400fbae7c5b4'),
('0ba09da2-cbd6-430a-948c-532f6f30b191','64534108-af44-44c8-9a94-400fbae7c5b4'),
('65697bdb-3354-4b2b-ae0a-a85ed3572d82','890e518e-bf49-4422-ab47-c5f3c5287bd8'), -- Gran Anejo
-- ===== Goslings =====
('6da31c6e-88b3-46f8-927d-f7b9ba734dfb','09fc04b6-576f-4ab7-8027-c23a76ce71b8'), -- Black Seal (5 varianter)
('09939e32-d5a1-41a7-a673-01ad67ac22b0','09fc04b6-576f-4ab7-8027-c23a76ce71b8'),
('ade338f0-4192-4d13-be74-b9dd2f040372','09fc04b6-576f-4ab7-8027-c23a76ce71b8'),
('f2bb5c01-e2ad-480e-9b52-025761aee1c9','09fc04b6-576f-4ab7-8027-c23a76ce71b8'),
('ad635dd7-9589-4a5b-b3ad-e4e64e5295d6','0b9475b2-e895-484c-a7f5-0ec3c79e9746'), -- Golden Seal
-- ===== Mount Gay =====
('c4a482cf-8e37-4c04-8e57-56d2cd1567c0','91f92547-c8fa-4ead-a75e-8ff64678d4fb'), -- Eclipse 70cl (4 varianter)
('cca2f4bb-1f8a-46fa-8e8a-c5a1c2e1410a','91f92547-c8fa-4ead-a75e-8ff64678d4fb'),
('d1d59f41-8307-48ff-9636-fe5e9cef076b','91f92547-c8fa-4ead-a75e-8ff64678d4fb'),
('9f64d511-c78b-4de3-97fe-4dab3abac098','91f92547-c8fa-4ead-a75e-8ff64678d4fb'),
('3b1db632-48f8-4e9d-8ae3-7ffe59d0f267','0f0c1443-22d7-48e0-a587-c94384f92ce5'), -- Black Barrel
-- ===== Volbeat =====
('f565ed14-7119-4acc-963d-b6dc6aedf49b','119da511-4b3a-4973-8755-2bfdac56016c'),
-- ===== Diplomatico =====
('19fcb56c-99c7-4c90-b131-ea76c3a235c3','083a6918-231e-45bc-87a8-848f8420a252'), -- Reserva Exclusiva (5 varianter)
('a58b149e-70ec-46e3-9dbc-e239eb16b323','083a6918-231e-45bc-87a8-848f8420a252'),
('048bbaf7-13f2-4df9-9c92-9ce45055e746','083a6918-231e-45bc-87a8-848f8420a252'),
('96846f0e-17af-49a9-a8da-c3625232815e','083a6918-231e-45bc-87a8-848f8420a252'),
('84f60f56-0c85-4540-9b57-66eb5a57a713','083a6918-231e-45bc-87a8-848f8420a252'),
('e4e5ff1f-fe7c-4060-9e07-a5d1826299c4','b0cca570-6423-4455-82e6-59d378f6321b'), -- Mantuano (3 varianter)
('0781c152-e911-49e0-b099-f1db6f6591b8','b0cca570-6423-4455-82e6-59d378f6321b'),
('a38c7f27-5a5d-41fb-b99e-300bba9d1c8b','b0cca570-6423-4455-82e6-59d378f6321b'),
('0fb4d92e-9234-4eb4-9b9c-8e78769f6b6a','2cf1a797-a1fa-4a17-94d0-96cf006b1fea'), -- Planas
('162a69c5-aadc-4e49-abd4-3b3437ea8bcf','26055bb4-3e8c-4009-994a-9c5edde9734c'), -- Seleccion de Familia (ABV-fiks)
('7472a448-4fa0-4cc9-bbbe-af73e3798e62','1c4ad9a4-49d2-4704-85aa-d7128a24a1fd'), -- Single Vintage 2008
-- ===== Lazy Dodo =====
('133687b8-f47e-494a-b3b3-cff8b2898c69','6e577bc1-ca78-49ff-ad92-fff93c303bd1'), -- 12 year
('0f4d5c59-8433-48d7-8452-24e501dd6839','447a900a-3a70-43cd-b35e-911402cfca3d'), -- Grapefruit & Litchi
('ed4aa56f-3bd6-4f56-a473-d9aca3f0ca3e','f1036406-e0b6-4832-a5a2-18c98218912f'), -- Passionfruit & Mango
-- ===== Don Papa =====
('d739b2cf-4d02-4936-91f8-3df30cef9e33','9aff6df4-8034-4a54-82bf-a54005a6fd61'), -- Gayuma
('93da087b-90c5-4b73-aafa-0abe137eafe0','82aa8f21-fb7b-4d68-8c0a-396e93b5896e'), -- Rye Cask
-- ===== Infernal =====
('76008bd1-10cb-4ae3-a328-89058ec95862','937b9dc8-89ed-4aff-98e6-61fdae6dc58f'),
('8ea32118-903e-4306-8172-4dfcef11d4c5','937b9dc8-89ed-4aff-98e6-61fdae6dc58f'),
('2d7a5020-024f-4d2f-956c-7dedd33ef4e8','937b9dc8-89ed-4aff-98e6-61fdae6dc58f'),
-- ===== Dictador / Bacardi =====
('1ef4ec77-68b7-426d-82eb-068379d268f3','0748d355-2633-424a-87eb-8811738afd65'), -- Dictador 12
('dc7d42fd-7ea9-479e-a6cb-82569b4e6140','f4bac1d1-c10f-408a-b64a-c54c884111ba'), -- Bacardi Diez 10
('f0185777-1873-4027-b92a-b0bcfab4a35d','9e71238c-e711-4280-8754-63085377a38c'), -- Carta Blanca
('5c0a1522-b1a2-4db1-afe8-27bf6e18d7df','5c67fdf5-46e3-4b9d-a9b9-25350fb83d01'), -- Razz
('b83709a7-8497-4461-8471-dd741e850802','169e6fcc-6164-4450-9b56-fd60f281c1d0'), -- Coconut (8b66660a abv 32% LADT STÅ — tvivl)
('73dc9b4f-7abc-4fad-b422-ecf0ecbdb8c1','73ca2edb-34ec-45b7-ba80-66bcef9dacbb'), -- Spiced
-- ===== Baracuda =====
('d6a052c5-8b57-43e3-a866-e2ce33b55a46','64af4bae-c692-4c84-b966-a20caed64102'),
('08d417a8-d8eb-406f-b90b-fa0050b2af73','527690ca-69cd-4fc2-8b4a-d1889fe2c7a5'),
('d75aaa30-b66e-4458-aa56-f8592a63563c','49209119-8722-4c25-aa67-644580a72fc0'),
('dadcb84a-88ec-47dc-9bdd-531074a497f4','e2b7fa9f-e7ff-466b-a641-ddb8187f484d'),
-- ===== Øvrige whisky.dk/barlife/uhrskov FL-par (Liste B) =====
('db5dd672-5481-4f29-beae-618e98a420e9','43a46f2f-b9b0-4529-9ce5-f9e473198821'), -- A.H. Riise Black Larimar
('df4462be-ba3b-4822-b3d0-5a6b1ae0162e','8be065c9-e3b0-478f-b59b-e86e9cce4b74'), -- Admiral Rodney Formidable
('78f54deb-1b12-468d-a8b3-209ae682902d','29131968-734f-48d8-8e4b-fd60cdb62831'), -- Admiral Rodney Monarch
('acd34839-730e-402e-9848-1977177ed894','a334b8ef-2263-4760-9ab9-77b918d5d093'), -- Admiral Rodney Princessa
('77738c52-1548-4424-a417-2a651a95ba95','137f2728-d5cc-4111-ab10-8c72caed6f90'), -- Admiral Rodney Royal Oak
('e01a8853-75b2-4c3a-b874-e918ebe24aa4','855fbb26-3233-4509-8127-19ba537de925'), -- Belizean Blue
('a3b99dde-b061-4b5a-a1f1-4ba212336832','0b7443be-245b-43c5-a389-9c7f3cead8d3'), -- Black Tot
('3498cee6-c639-47df-93ab-4695a02dbdda','7c725a06-7b94-4ebc-af5d-a33ed2da650a'), -- Bornholm Rocky 242
('0e2bedf1-ba80-42fa-970b-5d862ee8428e','4d979701-840e-45d5-801a-d58692f45a5b'), -- Botran 18
('9da16856-bdd9-4112-b3a5-f522db870c0e','0c4f4ad3-3306-41db-9a6e-3fa4be15951a'), -- Bumbu Original
('051ed735-8658-4d34-95d9-2a4fc46d055a','7d50bf37-9a74-445a-8c33-074dac4fb84e'), -- Bumbu XO
('16007f47-e5d0-4723-8dff-a34d1b8345b1','522cd96e-fb77-4cd2-93f8-2b92f33fcca1'), -- Ypióca Ouro
('78448ad8-063f-4e13-863a-eb72e6e41ce0','55206add-1c9c-4eba-82f0-c125b8f5a917'), -- Ypióca Prata
('2f67d588-8254-4397-a570-3fa9b3864d0e','f5d76a71-a9ac-4cd6-8029-6b342473f1d4'), -- Cane Island Jamaica
('6fc81a72-bd78-4db7-88a9-7239e8679532','63d87b9d-0249-4a42-87c0-4cf5dcbea56a'), -- Cane Island Trinidad
('1e21a88e-9450-479a-805c-dc629ba01d7f','e322c265-bd6f-4061-ad36-043810350dcd'), -- Captain Morgan Spiced
('cba839a0-2cf1-422e-8de4-fea1c9b08610','9d02b5af-247d-4a10-95c7-521fb104804d'), -- Captain Morgan Tiki
('564648fb-8640-49e7-9782-1862796a7de0','a0d3b82e-1b5a-45bf-bd4c-5774c90f552c'), -- Centenario Gran Legado
('b9dcd0fe-2f14-4e38-82a2-8a05223a0644','2d3f8b40-6fbf-4972-8565-8a08036600ba'), -- Chairmans Reserve Spiced
('2d99af85-a0d5-4ed2-93ec-ac35cafd88e3','3029ef63-a496-42ff-8c1b-b3dacb3469fa'), -- Clairin Communal
('3ff687e4-4da4-4dbc-afca-850f9dccca9f','82fc3056-c85e-43f1-bf3f-aacbe27ee228'), -- Come Hell or High Water
('e134d253-84df-423a-936e-0af069f337b2','705874d1-967b-4db3-a187-4689b4335c88'), -- Compagnie Caraibes
('daf653ab-08f4-45cf-a271-e4694ec27658','14d81ff5-763c-43e9-845c-23ef8da1c3fc'), -- Compagnie Jamaica Navy
('bbea5d26-28e9-43e3-b7f5-c28cc1c27775','9c621700-6ad5-43d7-8741-dc8097050463'), -- Cortez Blanco
('6aa8ae9f-4a7b-40f2-abd5-85711b384f19','13fd058d-3967-4b90-93a1-f9c2ab52d683'), -- Crossfire Hurricane
('fc469fd3-9b16-4466-9f6d-39cb50b0d4df','43ed8291-7c03-41b1-aa91-2b373debcfe4'), -- Doorly's 14 (ABV-fiks)
('5e3d5f9d-f492-40e0-8751-120152d25a0a','73c8c45a-bc46-48c5-ae69-4b3e9e329e52'), -- Doorly's 5 (ABV-fiks)
('6b869ff7-af9f-4eb0-9a56-94df292912d7','f672281f-f033-4379-8230-891ca544a84a'), -- Dos Maderas Atlantic 70cl
('1616bba1-0c06-4d4f-a251-eb58cd79a563','7104e012-86d6-45ec-ba31-d87ba70e395e'), -- Dos Maderas Origens
('83d22192-3d7c-48d4-9b05-3d548d51033b','fcd29db4-548e-4c4f-9a28-1001130d3e4e'), -- El Ron Prohibido 15
('df54a845-d0f1-42b4-8f4f-d61dc3d22742','bfc5aa10-469c-41dd-bbc4-5103c38009ae'), -- Espero Coconut
('6d9ee885-90eb-439a-a18b-3915fb807c84','3c39ff85-1806-4bb5-a318-9f3801de4343'), -- Flor de Cana 12
('f6b1c3f0-6d73-4478-8585-a37e02dfe846','5b34651e-4319-4cca-88fd-562aceaeb496'), -- Foursquare Penultimus
('565e4c78-e61d-431f-9b6c-3d1f881e3049','d8647a22-dc66-4b53-a7dd-20d9764d5ca8'), -- Great Dane Dark
('87483ac4-f6b2-4e43-acd0-84ebb50c501d','169b8db4-23fa-4be7-b4f7-2fa70eac074e'), -- Hansen Golden
('7cd7d98d-1eb6-493a-9f65-b344c61369ba','33769b6b-1784-4c9a-bb8d-fff35073966e'), -- Kraken
('fed72fd7-31b6-4e38-b373-2269de015922','30917a5f-b93a-4ae1-a9d4-79af5d36cafd'), -- Lamb's Navy
('66b50b26-b654-4253-9562-11e663c7248f','bf10f7db-7392-4ced-b431-4762319f272f'), -- Legendario Elixir
('336bc74b-92aa-4f67-b93a-486accdff500','97a07855-29f8-4ba1-a81e-56fd5a3463d3'), -- Magnifica XP
('32d9de54-e0f5-4f8b-9c50-2396f9396067','a7f8e6d0-5606-4690-a677-272128302aa4'), -- Malibu 1L
('3b9bb2c3-e9d2-487c-935a-5b4f9f3dbb98','4af77397-6c04-48fc-977f-f058ef638950'), -- Malteco 10 YO
('0845aa44-a582-4b6b-9332-4e2f9a92da0d','b730e797-7cca-4674-a867-b264342cc397'), -- Matusalem 15
('6306dc0c-2381-46c6-bb11-5822964aaae9','a40e4135-3b7a-44a6-af35-0962a566c002'), -- Matusalem 23
('a9f8836a-881b-4215-a3a2-5ab95226375f','08f91b89-dde7-4e97-82d1-02d85bfe7884'), -- Naga Anggur
('f95c0778-48fa-497c-9110-95133637e9d6','1925f921-cff9-4b82-a672-4b402ebdf5f9'), -- Navy Island XO
('b72fd38a-1186-42c6-8a0d-081ceb178754','5565d0ba-5798-4942-8f7d-563a6e934764'), -- Negrita White
('152df824-2c23-437a-b097-d3c42db93bae','5d12b794-c63c-4e5f-b113-e21aaa7275c9'), -- Old St. Andrews
('fbcbfba4-276c-46be-bebb-ea1e8244ebb9','2d64be54-3ff0-4354-ad6c-e61d57fc4460'), -- Old St. Croix Black Barrel
('2ae2d980-39e0-47e0-b87b-5d95e950f1e0','ea1989e6-1fb1-4ec7-b5ac-dff79f7e7e10'), -- Old St. Croix Orange
('30ff3a50-6741-4d9a-9d09-4f4e37eea5f0','c608600d-5b92-4114-b38d-f94d0428ba8b'), -- Old St. Croix Navy
('55c60863-75b9-43eb-804e-fb56beb09338','0a1e49b7-ef72-4991-9ea1-5f2c6ce8f7dc'), -- Old St. Croix Ambre d'Or
('4a3ceeed-081e-4dd8-9e84-a2ec37b32c9a','90e9f743-7d5d-41e6-9f32-5ec15f7f2500'), -- Old St. Croix Black Edt
('06d61008-efbf-4f27-b8dc-701368b2b60c','1aade907-ec4c-4617-ab16-014b784f0bba'), -- Old St. Croix La Galante
('349ff891-4298-41b8-b060-1f3863f7edeb','1aade907-ec4c-4617-ab16-014b784f0bba'),
('c964b840-ee2c-4f02-9f59-e20b67f64f65','1aade907-ec4c-4617-ab16-014b784f0bba'),
('5376df4e-b424-44f1-a78e-4b75498a8f6a','c0a0720e-ebe1-4ee2-a5bf-566e5fe405be'), -- Old St. Croix Frigate Jylland
('4919a8f9-93c9-41ba-ae94-bf6696e1e1f0','40955118-2064-417a-bdf4-1112e5c44fd7'), -- Old St. Croix Thin Blue Line
('b247ede1-5613-4f26-a152-443b47c787a8','83c2f3e8-2d5e-43e0-bad2-a19e7b19ac31'), -- Old St. Croix XO Tribute
('20949ff5-f511-45f9-b2f7-0fb444f28283','88e9be1c-c579-41e8-965e-a8d0e252b365'), -- Pampero Blanco (3 varianter)
('6ad9bc0d-bd9a-496b-9fa0-23a8a3a364f1','88e9be1c-c579-41e8-965e-a8d0e252b365'),
('96dcf320-13cb-4ca7-b466-44f5976e4c47','88e9be1c-c579-41e8-965e-a8d0e252b365'),
('28c9feee-564c-43f5-891d-70ca44c10440','381119bd-973f-410a-b9b5-0ff380a4d6d3'), -- Pampero Especial
-- ===== Patridom =====
('b9d9782a-5c40-41b0-a8d1-38b18c788bb1','d1631738-9b5a-4198-847c-3c0b2ed4c216'), -- Elixir de Ron
('30b5b90b-55d3-4dd6-b3fe-229a4051592e','6a6b718f-cf73-423e-b8d9-48ff0314c1ec'), -- Gran Reserva
('ba8982da-0edc-4767-a807-584d5f050ea6','8fc687f0-ed4e-4a22-a0e0-66551fb3cca2'), -- Navidad
('7942dd18-c328-4827-a796-cab6206766d8','1ae9cfba-51d5-4db1-b2f1-2a54ef23cd1e'), -- Reserva Especial
('505a9118-cdb3-4ba3-93f0-4774c46e3e49','fafed3ff-1866-4dfe-8f50-d2883cc1af2d'), -- Seleccion Exclusiva
('db2fd962-6d5e-43ea-8381-31742ebd2054','48887591-9231-49ac-8faf-2502c65e0660'), -- XO Cask 50cl
('a26ac032-37af-4d16-aa89-70b9a0f1fd09','44f94be4-1a03-4ed5-b96a-09efab48db6c'), -- XO 70cl
('9ec448bc-3754-4434-9b19-753cf61ed425','167c173c-1636-4afd-a2be-92cc2b9bba2d'), -- XO Cherry Wine
('a2228401-a5fb-45ca-b4f3-914964cb33e7','23bf5396-ec2c-4b78-a8db-664ab0a71cfc'), -- Ron Patridom XO 42%
-- ===== Plantation/Planteray =====
('5bbcc781-bd18-4ff2-a912-9d6dd99bb7f2','60e2378a-1415-49e8-becd-64261be015b9'), -- Isle of Fiji
('c7572022-06e7-441e-9a64-d0e2812509f4','6e0355cf-3b99-4a45-9ea3-d0f9b7a7e362'), -- 20th Anniversary
('de0b8d6d-7e49-4048-98ef-140e8e954bec','eb803939-6be2-4f00-98f3-4dd3f5429e59'), -- 3 Star White
('5bd67e83-07dd-4b4a-9e6f-aaba0b6aea2b','2490ec55-3c52-4f5f-b305-35eda62abc6c'),
('1b38ad9f-112d-4cc1-8ea5-950228ef6916','9a4d51a4-4f83-4476-84f1-33d28d152403'), -- Barbados Grande Reserve
('f89e9871-2893-4050-8c9f-c5da8176b782','8602eab3-8208-496a-a29c-f5df0362f625'), -- Cut & Dry Coconut
('3049fdf4-e838-4ef3-a6f7-fbb177cf5fa3','0463bcdf-d62a-4505-8edf-1b20c1b78f84'), -- Isle of Fiji FL
('69b14b32-9bb6-4c40-b76a-a96065827b89','5ad4aa05-3c2a-49b2-839b-c83cf21b24a0'), -- Long Pond Juuls 100th
('252f27a1-e922-4e00-98a5-a3d239c79d69','c2f5fb35-933d-4dfe-b587-d1eb3e8a23a3'), -- Mauritius 2014
('ab70a069-a0b5-4e1f-aded-7aca27d92b1e','cee96f04-ee13-4dd9-ae86-e3965332ac44'), -- Mister Fogg
('4335537d-2c4b-46d2-a79a-d494787aad8e','2f293987-2250-40ef-b84d-8928a183e560'),
('630ad47b-2ec4-4dd5-844b-8ce2af584886','36049a2a-fac9-4827-bae1-51d62e496435'), -- O.F.T.D.
('e37ac106-98c4-4dc6-8970-3981ac6e7f6f','037ebc09-aada-409b-909d-bfc5cfac54d9'), -- Original Dark
('13391493-30f0-4086-ae62-9549a542d52c','221bc442-8799-4e46-acf7-d6ef2b88e132'),
('ffe5f2ab-a7b3-4615-960d-e6b35820885e','5064c94a-efad-4504-9b30-9c910ea409cd'), -- Pineapple
('dd24db9f-f354-4ffd-b3d8-a7fbc85575ed','15aed0c4-7e18-4fc8-bf0d-ab13cab61913'), -- Australia 2016
('47cfb916-ccda-4886-9338-bd6974219cab','adb1ed47-ae68-48e7-acd4-4d68dd1ebfc7'), -- XO 20th kasse m/2 glas
('27ebdc8f-fd13-4a3f-9e53-55884663f8ec','e044e72d-0601-43ab-96f2-c23642111206'), -- XO PX Sherry
-- ===== Øvrige =====
('8b6229cd-a907-410b-9cdd-d62f10668acf','4db2200f-592c-49d5-8495-cc2aaa46dcf9'), -- Puerto de Indias Ron Miel
('57d13815-bac7-414a-9146-dd5c3ad6f397','edfd3d8d-fcdf-417c-8b65-fb89ef2e868d'), -- Puntacana XOX
('9dfb390d-300c-45b8-b7d3-54cb05b9c24c','0d7a867f-0fe9-4472-9cb4-ac631c6798cc'), -- Pusser's Navy
('92f3de19-f641-49d3-a87b-03772b23b3d0','78c0041f-9362-4b83-81c7-cf42b8a48cda'), -- Pusser's 15 år
('bb6c977e-e3b5-446f-ac49-02ed6d6efd6d','c17dc57d-f81e-46ad-aea1-b9c11fe12ddc'), -- Pusser's Gunpowder
('20bc55c8-ee14-4ac7-a685-080c9b820f90','3a76015f-3247-4fe7-ad52-62b85c6bfdfd'), -- Pusser's Night Watch
('a0f40a8d-078f-4e59-ad9f-d79476d526f9','79d5b74b-ca73-478e-89a1-5e23df8f3232'), -- Pyrat XO
('ef2f97fd-c075-4acd-92e7-4a400128d845','ff408305-2ed7-4c7f-9856-d5d889100af3'), -- Rammstein Blended
('a7cf775e-97c4-4170-826d-9bc9d78bcd06','d8f72f38-26d0-40eb-a443-86d73d6e8928'), -- Rammstein FL 70
('9c22ce3e-046a-43a9-b5b5-b5e15109778b','363c63ed-e7b2-482b-9f52-1c57aa1d299d'), -- Rocky Island 373
('a9a214d6-1a17-45c8-b4e7-ac18ecaee7b4','159e4156-cb68-4d2c-a3cc-b4719026ec05'), -- Ron Colon Dark
('6d228cee-3234-40c8-88c4-998d28d10b87','a41681d5-1007-4ee2-9835-7e7baba55b3a'), -- Ron Miel Indian
('2b91b825-9e2d-4ee7-a580-baf15a1d7402','58d5667b-af38-472c-b7d5-8f21163adabd'), -- Ron Panamonte 12
('fd9545f6-4992-408a-99ef-375f85a53f47','53cb60be-998b-4cd6-97bd-859c044a6899'), -- Ron Relicario
('ac383a2c-969f-4c9d-b6f9-aeefd19bdb8b','97c23499-1faa-49be-8c14-c11c502a06a8'), -- Ron Santisima 3 YO
('c945bf05-aad2-4fcc-8c16-873edb3b4d53','38a4a4cf-1b02-4d68-931a-9640933af973'), -- Kirk & Sweeney Gran Reserva
('e9109e4e-1dc3-4bcf-9d75-f7026306d16d','f1d0ae86-3181-4dac-958a-5c61d257f401'); -- Kirk & Sweeney Reserva DR

-- Sikkerhedsvagter
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM fusion5_pairs GROUP BY taber HAVING count(*) > 1) THEN
    RAISE EXCEPTION 'Samme taber optræder i flere par — AFBRUDT';
  END IF;
  IF EXISTS (SELECT 1 FROM fusion5_pairs p WHERE p.taber = p.keeper) THEN
    RAISE EXCEPTION 'Par med taber = keeper — AFBRUDT';
  END IF;
END $$;

CREATE TEMP TABLE fusion5m_pre AS
SELECT (SELECT count(*) FROM products) AS produkter,
       (SELECT count(*) FROM product_retailer_links) AS links;

-- 1) KONFLIKT-MODEL (fuld): samtlige links i hver klynge = keeperens egne +
--    ALLE tabernes links. Pr. (keeper, forhandler) vælges ÉT kanonisk link;
--    alle øvrige er konflikter. Derved fanges både "keeper har forhandleren i
--    forvejen" OG "to tabere deler forhandler".
CREATE TEMP TABLE fusion5_all_links AS
SELECT kl.id AS link_id, p.keeper AS keeper, kl.retailer_id AS retailer_id
FROM fusion5_pairs p
JOIN product_retailer_links kl ON kl.product_id = p.keeper
UNION ALL
SELECT l.id, p.keeper, l.retailer_id
FROM fusion5_pairs p
JOIN product_retailer_links l ON l.product_id = p.taber;

CREATE TEMP TABLE fusion5_canon AS
SELECT keeper, retailer_id, min(link_id::text)::uuid AS canon_link_id
FROM fusion5_all_links
GROUP BY 1, 2;

CREATE TEMP TABLE fusion5_conflict AS
SELECT a.link_id AS loser_link_id, c.canon_link_id AS keeper_link_id
FROM fusion5_all_links a
JOIN fusion5_canon c ON c.keeper = a.keeper AND c.retailer_id = a.retailer_id
WHERE a.link_id <> c.canon_link_id;

-- 2) Flyt priser fra konflikt-links til kanon-links (drop samme-dags-dubletter)
UPDATE prices pr
SET link_id = c.keeper_link_id
FROM fusion5_conflict c
WHERE pr.link_id = c.loser_link_id
  AND NOT EXISTS (
    SELECT 1 FROM prices px
    WHERE px.link_id = c.keeper_link_id
      AND px.scraped_at = pr.scraped_at
  );

-- 3) Slet konflikt-links. Tilbageblevne priser på dem er pr. konstrktion
--    samme-dags-dubletter (NOT EXISTS-dedupe skippede dem, fordi kanon-
--    linket allerede havde en pris den dag) — de ryddes med.
DELETE FROM prices pr
USING fusion5_conflict c
WHERE pr.link_id = c.loser_link_id;

DELETE FROM product_retailer_links l
USING fusion5_conflict c
WHERE l.id = c.loser_link_id;

-- 4) Flyt de resterende taber-links (pr. forhandler nu højst ét) til keeper
UPDATE product_retailer_links l
SET product_id = p.keeper
FROM fusion5_pairs p
WHERE l.product_id = p.taber;

DELETE FROM products pr
USING fusion5_pairs p
WHERE pr.id = p.taber
  AND NOT EXISTS (SELECT 1 FROM product_retailer_links l WHERE l.product_id = pr.id);

-- ABV-FIKS: fire keepere med åbenlyse parser-fejl i ABV
UPDATE products SET abv = 43 WHERE id = '9b4dd8c0-4429-4d3d-881f-1317466f3e35' AND abv = 15.0; -- Abuelo XII Three Angels
UPDATE products SET abv = 43 WHERE id = '26055bb4-3e8c-4009-994a-9c5edde9734c' AND abv = 90.0; -- Diplomatico Seleccion de Familia
UPDATE products SET abv = 48 WHERE id = '43ed8291-7c03-41b1-aa91-2b373debcfe4' AND abv = 10.0; -- Doorly's 14
UPDATE products SET abv = 40 WHERE id = '73c8c45a-bc46-48c5-ae69-4b3e9e329e52' AND abv = 90.0; -- Doorly's 5

SELECT
  (SELECT produkter FROM fusion5m_pre)                AS produkter_foer,
  (SELECT count(*) FROM products)                    AS produkter_efter,
  (SELECT count(*) FROM fusion5_pairs)               AS par_forslag,
  (SELECT count(*) FROM fusion5_conflict)            AS konflikt_links_haandteret,
  (SELECT count(*) FROM products pr JOIN fusion5_pairs p ON p.taber = pr.id) AS tabere_stadig_eksisterende,
  (SELECT count(*) FROM product_retailer_links l
   WHERE NOT EXISTS (SELECT 1 FROM products pr WHERE pr.id = l.product_id)) AS dovende_links_skal_vaere_0;

COMMIT;
