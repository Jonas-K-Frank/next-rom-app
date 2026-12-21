/**
 * Søge-parser: fortolker brugerens søgetekst som (tekstord + pris-interval).
 *
 * Udtrukket fra app/HomeClient.tsx (Jonas' valg 2026-12-21), så logikken
 * kan enhedstestes i tests/search.test.ts uden at mounte React-komponenter.
 *
 * Understøttede pris-mønstre (alle valgfrit med "kr."/"kroner" bagest):
 *   "under 200"           → maks-pris 200 (grænsen er EKSKLUSIV)
 *   "over 1000"           → min-pris 1000 (grænsen er INKLUSIV)
 *   "til 500"             → OMkring 500: ± 20 kr. (NEAR_PRICE_TOLERANCE)
 *   "fra 200 til 500"     → interval 200-500 ("til" er her slut-grænse,
 *                           ikke "omkring")
 *   "mellem 200 og 400"   → interval 200-400
 *   "200-500" / "200 - 500" (også lang tankestreg) → interval
 *   "1.000"               → tusindtals-punkt accepteres
 *
 * Stop-ord ("til", "og", "for" osv.) fjernes fra tekstsøgningen, så de
 * ikke søges på i produktfelterne.
 *
 * NB: Tallenøgleordene ("under", "over", "til", "fra", "mellem", "og")
 * indgår i URL-tekstens pris-kontrakt ved deling af søgninger — ændres
 * fortolkningen, bør tests/search.test.ts opdateres samtidig.
 */

const PRICE_NUM = "(\\d+(?:\\.\\d{3})*)";

// Tolerance ved "til X" uden startpris: ± 20 kr. omkring målet.
export const NEAR_PRICE_TOLERANCE = 20;

// Almindelige danske bindeord, der ikke skal søges på som tekst.
const PRICE_STOP_WORDS = [
  "til",
  "og",
  "for",
  "fra",
  "der",
  "med",
  "på",
  "i",
  "af",
  "en",
  "et",
  "mellem",
];

export interface ParsedQuery {
  /** Tilbageværende søgeord (mellemrums-separeret), stop-ord fjernet. */
  text: string;
  /** Min-pris inklusiv, eller null hvis ingen. */
  min: number | null;
  /** Maks-pris eksklusiv, eller null hvis ingen. */
  max: number | null;
}

export function parsePriceQuery(rawQuery: string): ParsedQuery {
  let text = rawQuery.toLowerCase();
  let min: number | null = null;
  let max: number | null = null;

  // Interval med tankestreg: "200-500" / "200 - 500" (også lang –).
  // Matcher FØRST, så det ikke fortolkes som "fra/til"-kombinationer.
  const range = text.match(new RegExp(`${PRICE_NUM}\\s*[-–]\\s*${PRICE_NUM}`));
  if (range) {
    min = Number(range[1].replace(/\./g, ""));
    max = Number(range[2].replace(/\./g, ""));
    text = text.replace(range[0], " ");
  }

  // "mellem X og Y" → interval (matcher FØR "til"/"under"/"over", så
  // "til mellem 200 og 400" ikke ryger i "til"-tolerancen).
  const mellem = text.match(
    new RegExp(`mellem\\s*${PRICE_NUM}\\s*og\\s*${PRICE_NUM}`),
  );
  if (mellem) {
    min = Number(mellem[1].replace(/\./g, ""));
    max = Number(mellem[2].replace(/\./g, ""));
    text = text.replace(mellem[0], " ");
  }

  // "under X" → maks-pris.
  const under = text.match(new RegExp(`under\\s*${PRICE_NUM}`));
  if (under) {
    const value = Number(under[1].replace(/\./g, ""));
    max = max === null ? value : Math.min(max, value);
    text = text.replace(under[0], " ");
  }

  // "over X" / "fra X" → min-pris. "fra" dækker "fra 200 til 500" og
  // markerer interval-sammenhæng, så "til" derefter er en slut-grænse.
  const over = text.match(new RegExp(`(?:over|fra)\\s*${PRICE_NUM}`));
  if (over) {
    const value = Number(over[1].replace(/\./g, ""));
    min = min === null ? value : Math.max(min, value);
    text = text.replace(over[0], " ");
  }

  // "til X" → OMkring X (± 20 kr.), medmindre et interval allerede er
  // i gang via "fra X": dér er "til X" den almindelige slut-grænse.
  const til = text.match(new RegExp(`til\\s*${PRICE_NUM}`));
  if (til) {
    const value = Number(til[1].replace(/\./g, ""));
    if (min !== null) {
      max = max === null ? value : Math.min(max, value);
    } else {
      min = Math.max(0, value - NEAR_PRICE_TOLERANCE);
      max =
        max === null
          ? value + NEAR_PRICE_TOLERANCE
          : Math.min(max, value + NEAR_PRICE_TOLERANCE);
    }
    text = text.replace(til[0], " ");
  }

  // Fjern efterladte pris-ord (kun når en pris blev fundet — ellers
  // skal "kr" stadig kunne søges på, hvis nogen ville det).
  if (min !== null || max !== null) {
    text = text.replace(/\bkroner\b|\bkr\b\.?/g, " ");
  }

  // Rens tegnsætning, split i ord og fjern stop-ord.
  const textWords = text
    .replace(/[^\p{L}\p{N}\s-]/gu, " ")
    .split(/\s+/)
    .filter(Boolean)
    .filter((word) => !PRICE_STOP_WORDS.includes(word));

  return { text: textWords.join(" "), min, max };
}

/** Minimal produkt-form til matching (undgår kobling til Supabase-typer). */
export interface SearchableProduct {
  name: string;
  brand: string | null;
  category: string | null;
  country: string | null;
  lowestPrice: number;
}

/**
 * Matcher ét produkt mod en søgetekst (inkl. pris-del).
 * Ordvis matching: ALLE ord skal findes ét eller andet sted i
 * produktets felter — "jamaica rom" matcher et produkt, hvor "jamaica"
 * står i land-feltet og "rom" i navnet/kategorien, selvom ingen ét
 * felt indeholder hele sætningen.
 */
export function productMatches(
  product: SearchableProduct,
  rawQuery: string,
): boolean {
  const { text, min, max } = parsePriceQuery(rawQuery);
  if (min !== null && product.lowestPrice < min) return false;
  if (max !== null && product.lowestPrice >= max) return false;
  if (!text) return true;
  const haystack =
    `${product.name} ${product.brand ?? ""} ${product.category ?? ""} ${product.country ?? ""}`.toLowerCase();
  return text.split(" ").every((word) => haystack.includes(word));
}
