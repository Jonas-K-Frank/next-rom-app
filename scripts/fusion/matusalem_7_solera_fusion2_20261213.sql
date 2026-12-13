-- ============================================================
-- Matusalem Solera 7 — fusion nr. 2 (2026-12-13)
--
-- Keeper:  bf682bf4-… (Kj&S-rækken "Ron Matusalem 7 Solera",
--          70 cl/40 %, brand+land+ABV+billede — har allerede
--          Kj&S + Whisky.dk links)
-- Taber:    271296b5-… ("Matusalem 7 Solera" — Spitus + Whiskyeksperten
--          deler denne række, 70 cl/40 % bekræftet i begge PDP-beskrivelser)
--
-- Land-diskussionen afgjort: Spitus kalder den "cubansk" (arven, 1872),
-- Whiskyeksperten + Kj&S siger Dominikanske Republik (produktionen).
-- Samme flaske — keeper beholder Dominikanske Republik.
--
-- Spitus' PDP-beskrivelse flyttes med til keeperen (Kj&S' JSON-LD
-- har ingen description).
-- ============================================================

BEGIN;

-- 1) Flyt Spitus + Whiskyeksperten links (og deres prishistorik) til keeperen
UPDATE product_retailer_links
SET product_id = 'bf682bf4-4e45-44ad-9fee-cdb4306ec8fc'
WHERE product_id = '271296b5-3b48-4d28-971f-cc0da2aaa6a2';

-- 2) Beskrivelse fra Spitus' PDP med over til keeperen (kun hvis tom)
UPDATE products
SET description = $desc$Matusalem 7 Y.O. Solera er en smooth cubanske klassiker, der aldrig går af mode.

Matusalem 7 er spiritussens svar på en perfekt strøget hvid skjorte: enkel, elegant og altid en sikker vinder. Den er skabt efter solera-metoden, hvilket giver en overraskende moden og afrundet smag for en 7-årig rom – og gør den til en af de mest alsidige flasker i sin klasse.

Smagen er blød, let sød og velafbalanceret med noter af karamel, vanilje, honning, mildt krydderi og et strejf af tropisk frugt. Den er ren og smooth nok til at drikke rent, men samtidig frisk og livlig nok til at løfte enhver cocktail.

Det er flasken, du hiver frem, når du vil have noget, der både er klassisk, let drikkeligt og fuld af cubansk charme. Matusalem 7 Solera er den gyldne allrounder, der altid leverer.

Som Mads ”Romhatten” Heitmann skriver:

”Matusalems 7års rom er en klassisk solera-lagret vaniljerom….. Det er en klart anbefalelsesværdig rom, hvis man leder efter en god opblandingsrom. Til en rom og cola sidder den lige i skabet og bestemt også når man ser på prisen. Så når du får tømt din Captain Morgan Spiced Gold og leder efter et alternativ, så tænk på Matusalem’s 7års rom.”

Vi vil blot tilføje, at den også sidder i skabet i en Piña Colada.$desc$
WHERE id = 'bf682bf4-4e45-44ad-9fee-cdb4306ec8fc'
  AND (description IS NULL OR description = '');

-- 3) Slet taber-rækken
DELETE FROM products
WHERE id = '271296b5-3b48-4d28-971f-cc0da2aaa6a2';

COMMIT;
