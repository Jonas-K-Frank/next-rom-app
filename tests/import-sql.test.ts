/**
 * Kontrakt- og sanity-tests for scripts/import/*_import.sql.
 *
 * Køres med: npx tsx --test tests/import-sql.test.ts
 *
 * Testen ændrer ingen filer og kalder ikke databasen. Den kontrollerer:
 * - CREATE TABLE, TRUNCATE før INSERT, RLS og import_shop-kald
 * - at INSERT-linjer kan parses og slutter med );
 * - in_stock, produkt-URL, pris, ABV og EAN
 * - at image_url-hostnames findes i next.config.ts images.remotePatterns
 */

import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { URL } from "node:url";
import nextConfig from "../next.config.ts";

type SqlRow = {
  lineNumber: number;
  table: string;
  columns: string[];
  values: string[];
};

const repoRoot = process.cwd();
const importDir = path.join(repoRoot, "scripts", "import");

const importFiles = readdirSync(importDir, { withFileTypes: true })
  .filter(
    (entry) =>
      entry.isFile() &&
      entry.name.endsWith("_import.sql") &&
      !/(backfill|split)/i.test(entry.name),
  )
  .map((entry) => entry.name)
  .sort();

const remotePatterns = (nextConfig.images?.remotePatterns ?? [])
  .map((pattern) => pattern.hostname?.toLowerCase() ?? "")
  .filter((hostname) => hostname.length > 0);

/** Splitter VALUES-indholdet ved kommaer, men ikke inde i SQL-strenge. */
function parseSqlValues(text: string): string[] {
  const values: string[] = [];
  let current = "";
  let inString = false;
  let index = 0;

  while (index < text.length) {
    const char = text.charAt(index);

    if (inString) {
      current += char;
      if (char === "'") {
        if (text.charAt(index + 1) === "'") {
          current += "'";
          index += 2;
          continue;
        }
        inString = false;
      }
      index += 1;
      continue;
    }

    if (char === "'") {
      inString = true;
      current += char;
      index += 1;
      continue;
    }

    if (char === ",") {
      values.push(current.trim());
      current = "";
      index += 1;
      continue;
    }

    current += char;
    index += 1;
  }

  if (inString) {
    throw new Error("Uafsluttet SQL-streng i VALUES");
  }

  values.push(current.trim());
  return values;
}

/** Returnerer en SQL-værdis tekstindhold, eller null for SQL NULL. */
function sqlValue(token: string | undefined): string | null {
  if (token === undefined) {
    return null;
  }

  const trimmed = token.trim();
  if (/^NULL$/i.test(trimmed)) {
    return null;
  }

  if (
    trimmed.length >= 2 &&
    trimmed.startsWith("'") &&
    trimmed.endsWith("'")
  ) {
    return trimmed.slice(1, -1).replace(/''/g, "'");
  }

  return trimmed;
}

function parseInsertLine(
  line: string,
  lineNumber: number,
  fileName: string,
): SqlRow {
  const trimmed = line.trim();
  if (!trimmed.endsWith(");")) {
    throw new Error(`${fileName}:${lineNumber}: INSERT-linjen slutter ikke med );`);
  }

  const match = trimmed.match(
    /^INSERT\s+INTO\s+([a-zA-Z0-9_.]+)\s*\(([^)]+)\)\s*VALUES\s*\(([\s\S]*)\)\s*;$/i,
  );
  if (!match) {
    throw new Error(`${fileName}:${lineNumber}: INSERT-linjen kunne ikke parses`);
  }

  const table = (match[1] ?? "").split(".").pop() ?? "";
  const columns = (match[2] ?? "")
    .split(",")
    .map((column) => column.trim().replace(/"/g, "").toLowerCase());
  const values = parseSqlValues(match[3] ?? "");

  if (columns.length !== values.length) {
    throw new Error(
      `${fileName}:${lineNumber}: ${columns.length} kolonner, men ${values.length} værdier`,
    );
  }

  return { lineNumber, table, columns, values };
}

function parseInsertRows(
  content: string,
  fileName: string,
  errors: string[],
): SqlRow[] {
  const rows: SqlRow[] = [];
  const lines = content.split(/\r?\n/);

  lines.forEach((line, index) => {
    if (/^\s*INSERT\s+INTO/i.test(line)) {
      try {
        rows.push(parseInsertLine(line, index + 1, fileName));
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        errors.push(
          message.startsWith(`${fileName}:`)
            ? message
            : `${fileName}:${index + 1}: ${message}`,
        );
      }
    }
  });

  return rows;
}

function requiredToken(row: SqlRow, column: string, fileName: string): string {
  const index = row.columns.indexOf(column);
  if (index === -1) {
    assert.fail(`${fileName}:${row.lineNumber}: Kolonnen ${column} mangler i INSERT`);
  }
  return row.values[index] ?? "";
}

function optionalToken(row: SqlRow, column: string): string | undefined {
  const index = row.columns.indexOf(column);
  return index === -1 ? undefined : row.values[index];
}

function hostnameMatches(pattern: string, hostname: string): boolean {
  const normalizedPattern = pattern.toLowerCase();
  const normalizedHostname = hostname.toLowerCase();

  if (normalizedPattern === normalizedHostname) {
    return true;
  }

  if (normalizedPattern.startsWith("*.")) {
    const suffix = normalizedPattern.slice(1);
    return (
      normalizedHostname.endsWith(suffix) &&
      normalizedHostname.length > suffix.length
    );
  }

  return false;
}

test("next.config.ts indeholder images.remotePatterns", () => {
  assert.ok(
    remotePatterns.length > 0,
    "Ingen hostnames fundet i nextConfig.images.remotePatterns",
  );
});

test("SQL-parseren håndterer apostroffer, kommaer og NULL", () => {
  const row = parseInsertLine(
    "INSERT INTO stg_test (name, url, price_dkk, in_stock, image_url, ean) VALUES ('Don Papa''s, Baroko', 'https://example.dk/p', 329.95, TRUE, NULL, '12345678');",
    1,
    "fixture.sql",
  );

  assert.equal(row.columns.length, 6);
  assert.equal(row.values.length, 6);
  assert.equal(sqlValue(row.values[0]), "Don Papa's, Baroko");
  assert.equal(sqlValue(row.values[2]), "329.95");
  assert.equal(sqlValue(row.values[4]), null);
  assert.equal(sqlValue(row.values[5]), "12345678");
});

test("SQL-parseren håndterer en indlejret vognretur", () => {
  const row = parseInsertLine(
    "INSERT INTO stg_test (name, url) VALUES ('Patridom Gran Reserva\r Rom', 'https://example.dk/p');",
    1,
    "fixture.sql",
  );

  assert.equal(sqlValue(row.values[0]), "Patridom Gran Reserva\r Rom");
});

test("hostname matching håndterer eksakte og wildcard-domæner", () => {
  assert.equal(hostnameMatches("cdn.shopify.com", "cdn.shopify.com"), true);
  assert.equal(hostnameMatches("*.supabase.co", "projekt.supabase.co"), true);
  assert.equal(hostnameMatches("*.supabase.co", "supabase.co"), false);
  assert.equal(hostnameMatches("cdn.shopify.com", "example.dk"), false);
});

test("der findes import-SQL-filer at kontrollere", () => {
  assert.ok(importFiles.length > 0, "Ingen *_import.sql-filer fundet");
});

for (const fileName of importFiles) {
  test(`${fileName}: kontrakt og data-sanity`, () => {
    const content = readFileSync(path.join(importDir, fileName), "utf8");

    assert.ok(!content.includes("\x00"), `${fileName}: Filen indeholder NUL-bytes`);

    const createMatch = content.match(
      /^[ \t]*CREATE\s+TABLE\s+IF\s+NOT\s+EXISTS\s+(?:public\.)?(stg_[a-zA-Z0-9_]+)/im,
    );
    const stagingTable = createMatch?.[1] ?? "";
    assert.ok(
      stagingTable,
      `${fileName}: CREATE TABLE IF NOT EXISTS stg_... mangler`,
    );

    const firstInsertIndex = content.search(/^[ \t]*INSERT\s+INTO/im);
    const truncateRegex = new RegExp(
      `^[ \\t]*TRUNCATE\\s+(?:TABLE\\s+)?(?:public\\.)?${stagingTable}\\s*;`,
      "im",
    );
    const truncateMatch = truncateRegex.exec(content);
    assert.ok(truncateMatch, `${fileName}: TRUNCATE ${stagingTable}; mangler`);

    if (firstInsertIndex >= 0) {
      assert.ok(
        (truncateMatch?.index ?? -1) < firstInsertIndex,
        `${fileName}: TRUNCATE ${stagingTable}; skal stå før første INSERT`,
      );
    }

    assert.match(
      content,
      /^[ \t]*ALTER\s+TABLE\s+(?:public\.)?stg_[a-zA-Z0-9_]+\s+ENABLE\s+ROW\s+LEVEL\s+SECURITY\s*;/im,
      `${fileName}: ENABLE ROW LEVEL SECURITY; mangler`,
    );
    assert.match(
      content,
      /^[ \t]*SELECT\s+\*\s+FROM\s+import_shop\s*\(/im,
      `${fileName}: SELECT * FROM import_shop( mangler`,
    );

    const errors: string[] = [];
    const rows = parseInsertRows(content, fileName, errors);

    for (const row of rows) {
      try {
        const nameToken = optionalToken(row, "name");
        const productName = nameToken === undefined ? null : sqlValue(nameToken);
        const location = `${fileName}:${row.lineNumber}${productName ? ` - ${productName}` : ""}`;

        const stock = requiredToken(row, "in_stock", fileName)
          .trim()
          .toUpperCase();
        assert.ok(
          stock === "TRUE" || stock === "FALSE",
          `${location}: in_stock skal være TRUE eller FALSE, fik "${stock}"`,
        );

        const productUrl = sqlValue(requiredToken(row, "url", fileName));
        if (productUrl) {
          const normalizedUrl = productUrl.toLowerCase();
          assert.ok(
            !normalizedUrl.includes("/opskrift/") &&
              !normalizedUrl.includes("/cocktail/"),
            `${location}: Produkt-URL peger på opskrift/cocktail: ${productUrl}`,
          );
        }

        const priceText = sqlValue(requiredToken(row, "price_dkk", fileName));
        if (priceText !== null) {
          const price = Number(priceText);
          assert.ok(
            Number.isFinite(price) && price > 20 && price < 100000,
            `${location}: price_dkk skal være > 20 og < 100000, fik "${priceText}"`,
          );
        }

        const abvText = sqlValue(requiredToken(row, "abv", fileName));
        if (abvText !== null) {
          const abv = Number(abvText);
          assert.ok(
            Number.isFinite(abv) && abv >= 10 && abv <= 95,
            `${location}: abv skal være mellem 10 og 95, fik "${abvText}"`,
          );
        }

        const eanToken = optionalToken(row, "ean");
        if (eanToken !== undefined) {
          const ean = sqlValue(eanToken);
          if (ean !== null) {
            assert.match(
              ean,
              /^\d{8,14}$/,
              `${location}: ean skal bestå af 8-14 cifre, fik "${ean}"`,
            );
          }
        }

        const imageToken = optionalToken(row, "image_url");
        if (imageToken !== undefined) {
          const imageUrl = sqlValue(imageToken);
          if (imageUrl) {
            let hostname = "";
            try {
              hostname = new URL(imageUrl).hostname.toLowerCase();
            } catch {
              assert.fail(
                `${location}: Ugyldig image_url, hostname kunne ikke udlæses: ${imageUrl}`,
              );
            }

            assert.ok(
              hostname,
              `${location}: image_url har intet hostname: ${imageUrl}`,
            );
            assert.ok(
              remotePatterns.some((pattern) =>
                hostnameMatches(pattern, hostname),
              ),
              `${location}: ${fileName} har image_url fra ukendt hostname "${hostname}", som mangler i next.config.ts images.remotePatterns: ${imageUrl}`,
            );
          }
        }
      } catch (error) {
        errors.push(error instanceof Error ? error.message : String(error));
      }
    }

    assert.ok(
      errors.length === 0,
      `${fileName}: ${errors.length} fejl fundet\n${errors.join("\n")}`,
    );
  });
}
