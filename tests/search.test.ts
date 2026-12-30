/**
 * Enhedstests for søge-parseren (lib/search/query.ts).
 *
 * Køres med:        npm test
 * Baggrund:         parseren blev udtrukket af app/HomeClient.tsx
 *                   (Jonas' valg 2026-12-21), så disse tests fanger
 *                   regressioner hver gang søgelogikken ændres — uden
 *                   at skulle teste manuelt i browseren.
 *
 * NB: Hvis en test her fejler efter en bevidst ændring af fortolkningen
 * (fx ny tolerance for "til X"), opdater forventningen i testen OG
 * nævn ændringen over for Jonas — fortolkningen er en produktbeslutning.
 */

import { test } from "node:test";
import assert from "node:assert/strict";
import {
  parsePriceQuery,
  productMatches,
  NEAR_PRICE_TOLERANCE,
} from "../lib/search/query.ts";

// --- Testprodukter (dækker de klassiske lande/kategorier) ---------------

const products = [
  { name: "Appleton Estate Signature", brand: "Appleton", category: "Rom", country: "Jamaica", lowestPrice: 450 },
  { name: "Havana Club 7 Años", brand: "Havana Club", category: "Rom", country: "Cuba", lowestPrice: 299 },
  { name: "Havana Club Selección de Maestros", brand: "Havana Club", category: "Rom", country: "Cuba", lowestPrice: 515 },
  { name: "Rhum Agricole VSOP", brand: "Neisson", category: "Rom", country: "Frankrig", lowestPrice: 349 },
  { name: "Bacardi Carta Negra", brand: "Bacardi", category: "Mørk rom", country: "Puerto Rico", lowestPrice: 169 },
  { name: "Plantation 20th Anniversary", brand: "Plantation", category: "Rom", country: "Frankrig", lowestPrice: 1200 },
];

const matches = (query: string) =>
  products.filter((p) => productMatches(p, query)).map((p) => p.name);

// --- 1. Ren pris-fortolkning ---------------------------------------------

test("under X → maks-pris, grænsen er eksklusiv", () => {
  assert.deepEqual(parsePriceQuery("under 500"), { text: "", min: null, max: 500 });
  assert.deepEqual(parsePriceQuery("under 500 kr."), { text: "", min: null, max: 500 });
  // 500 kr. selv er eksklusiv, så 515-kr-flasken SKAL være udelukket.
  assert.deepEqual(matches("under 500"), [
    "Appleton Estate Signature",
    "Havana Club 7 Años",
    "Rhum Agricole VSOP",
    "Bacardi Carta Negra",
  ]);
});

test("over X → min-pris, grænsen er inklusiv", () => {
  assert.deepEqual(parsePriceQuery("over 1000"), { text: "", min: 1000, max: null });
  assert.deepEqual(parsePriceQuery("over 1.000 kr."), { text: "", min: 1000, max: null });
  assert.deepEqual(matches("over 1000"), ["Plantation 20th Anniversary"]);
});

test("til X → omkring X ± 20 kr.", () => {
  assert.deepEqual(parsePriceQuery("rom til 500 kr."), { text: "rom", min: 480, max: 520 });
  // 515-kr-flasken er den ENESTE i [480, 520) — tester både at den
  // er med, og at 450-kr-flasken er udenfor.
  assert.deepEqual(matches("rom til 500 kr."), ["Havana Club Selección de Maestros"]);
});

test("NEAR_PRICE_TOLERANCE er 20 kr. (produktbeslutning 2026-12-21)", () => {
  assert.equal(NEAR_PRICE_TOLERANCE, 20);
});

// --- 2. Intervaller -------------------------------------------------------

test("tankestregs-interval med og uden mellemrum", () => {
  assert.deepEqual(parsePriceQuery("200-500"), { text: "", min: 200, max: 500 });
  assert.deepEqual(parsePriceQuery("200 - 500 kr."), { text: "", min: 200, max: 500 });
  assert.deepEqual(parsePriceQuery("Frankrig 200 - 400"), { text: "frankrig", min: 200, max: 400 });
  assert.deepEqual(matches("Frankrig 200 - 400"), ["Rhum Agricole VSOP"]);
});

test("mellem X og Y → interval (også med 'til' foran)", () => {
  assert.deepEqual(parsePriceQuery("mellem 200 og 400"), { text: "", min: 200, max: 400 });
  assert.deepEqual(parsePriceQuery("Frankrig til mellem 200 og 400"), {
    text: "frankrig",
    min: 200,
    max: 400,
  });
});

test("fra X til Y → interval, 'til' er slut-grænse (ikke ± 20)", () => {
  assert.deepEqual(parsePriceQuery("fra 200 til 500"), { text: "", min: 200, max: 500 });
  assert.deepEqual(parsePriceQuery("fra 500 til 400"), { text: "", min: 500, max: 400 });
  // Omvendt interval = tomt resultat (500 <= pris < 400 er umuligt).
  assert.deepEqual(matches("fra 500 til 400"), []);
});

// --- 3. Tekstsøgning ------------------------------------------------------

test("enkelte ord matcher land, brand, kategori og navn", () => {
  assert.deepEqual(matches("jamaica"), ["Appleton Estate Signature"]);
  assert.deepEqual(matches("havana club"), ["Havana Club 7 Años", "Havana Club Selección de Maestros"]);
  assert.deepEqual(matches("mørk"), ["Bacardi Carta Negra"]);
});

test("ordvis matching på tværs af felter", () => {
  // "jamaica" står i land-feltet, "rom" i kategorien — ingen ét felt
  // indeholder "jamaica rom", men produktet skal stadig matche.
  assert.deepEqual(matches("jamaica rom"), ["Appleton Estate Signature"]);
  assert.deepEqual(matches("cuba rom"), ["Havana Club 7 Años", "Havana Club Selección de Maestros"]);
});

test("små bogstaver og blanding matches case-insensitivt", () => {
  assert.deepEqual(matches("HAVANA"), ["Havana Club 7 Años", "Havana Club Selección de Maestros"]);
  assert.deepEqual(matches("abuelo"), []); // findes ikke i testdata
});

// --- 4. Kombinationer og rod ---------------------------------------------

test("land + pris kombineret (Jonas' egne regressioner)", () => {
  assert.deepEqual(parsePriceQuery("Jamaica rom til 500 kr."), {
    text: "jamaica rom",
    min: 480,
    max: 520,
  });
  assert.deepEqual(matches("Jamaica rom til 500 kr."), []);
  // 450 kr. ligger under 480 — korrekt udelukket.
  assert.deepEqual(matches("jamaica under 500"), ["Appleton Estate Signature"]);
});

test("stop-ord fjernes fra tekstsøgningen", () => {
  assert.deepEqual(parsePriceQuery("rom til 500 kr."), { text: "rom", min: 480, max: 520 });
  assert.deepEqual(parsePriceQuery("rom og cuba"), { text: "rom cuba", min: null, max: null });
  // "rom og cuba" skal matche det samme som "rom cuba":
  assert.deepEqual(matches("rom og cuba"), matches("rom cuba"));
});

test("tegn og mellemrum skader ikke søgningen", () => {
  assert.deepEqual(parsePriceQuery("  jamaica!!!  "), { text: "jamaica", min: null, max: null });
  assert.deepEqual(parsePriceQuery("   "), { text: "", min: null, max: null });
  assert.deepEqual(matches("   "), products.map((p) => p.name)); // alt = intet filter
});

test("fristående tal behandles som tekst, ikke pris", () => {
  // "45" uden nøgleord er IKKE en pris — der søges på tallet som tekst.
  assert.deepEqual(parsePriceQuery("45"), { text: "45", min: null, max: null });
});

// --- 5. Edge cases og dirty data -----------------------------------------

const productAtPrice = (lowestPrice: number) => ({
  name: "Grænseprodukt",
  brand: "Test",
  category: "Rom",
  country: "Testland",
  lowestPrice,
});

test("null i brand, category og country kaster ikke fejl", () => {
  const dirtyProduct = {
    name: "Enkel Rom",
    brand: null,
    category: null,
    country: null,
    lowestPrice: 250,
  };

  for (const query of ["rom", "jamaica", "ÆØÅ", "under 300", ""]) {
    assert.doesNotThrow(() => productMatches(dirtyProduct, query), query);
  }
  assert.equal(productMatches(dirtyProduct, "rom"), true);
  assert.equal(productMatches(dirtyProduct, "jamaica"), false);
  assert.equal(productMatches(dirtyProduct, ""), true);
  assert.equal(productMatches(dirtyProduct, "under 300"), true);
  assert.equal(productMatches(dirtyProduct, "under 250"), false);
});

const accentedProduct = {
  name: "Añejo Reserva",
  brand: "Års Destilleri",
  category: "Æøå-rom",
  country: "Curaçao",
  lowestPrice: 500,
};

test("accenter og danske tegn matcher case-insensitivt på tværs af felter", () => {
  for (const query of ["añejo", "AÑEJO", "års", "ÅRS", "æøå", "ÆØÅ", "curaçao", "CURAÇAO"]) {
    assert.equal(productMatches(accentedProduct, query), true, query);
  }
});

test("nuværende adfærd: søgning uden accenter matcher ikke accenterede tegn", () => {
  // Dokumenterer den nuværende kontrakt: Der er ingen accent-folding endnu.
  assert.equal(productMatches(accentedProduct, "anejo"), false);
  assert.equal(productMatches(accentedProduct, "ars"), false);
  assert.equal(productMatches(accentedProduct, "curacao"), false);
});

test("under og over 500 har præcise eksklusiv/inklusiv-grænser", () => {
  assert.equal(productMatches(productAtPrice(499), "under 500"), true);
  assert.equal(productMatches(productAtPrice(500), "under 500"), false);
  assert.equal(productMatches(productAtPrice(500), "over 500"), true);
  assert.equal(productMatches(productAtPrice(499), "over 500"), false);
});

test("til 500 bruger intervallet [480, 520)", () => {
  assert.equal(productMatches(productAtPrice(479), "til 500"), false);
  assert.equal(productMatches(productAtPrice(480), "til 500"), true);
  assert.equal(productMatches(productAtPrice(500), "til 500"), true);
  assert.equal(productMatches(productAtPrice(519), "til 500"), true);
  assert.equal(productMatches(productAtPrice(520), "til 500"), false);
});

test("tusindtals-punktum virker i mellem- og tankestregsintervaller", () => {
  assert.deepEqual(parsePriceQuery("mellem 1.000 og 1.500 kr."), {
    text: "",
    min: 1000,
    max: 1500,
  });
  assert.deepEqual(parsePriceQuery("1.000-2.000"), {
    text: "",
    min: 1000,
    max: 2000,
  });
  assert.equal(productMatches(productAtPrice(999), "mellem 1.000 og 1.500 kr."), false);
  assert.equal(productMatches(productAtPrice(1000), "mellem 1.000 og 1.500 kr."), true);
  assert.equal(productMatches(productAtPrice(1500), "mellem 1.000 og 1.500 kr."), false);
  assert.equal(productMatches(productAtPrice(1000), "1.000-2.000"), true);
  assert.equal(productMatches(productAtPrice(2000), "1.000-2.000"), false);
});
