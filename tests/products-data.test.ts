/**
 * Enhedstests for de rene datatransformationer i lib/data/products.ts.
 *
 * Køres med: npx tsx --test tests/products-data.test.ts
 * Der bruges ingen Supabase-forbindelse eller Next.js request-context.
 */

import { test } from "node:test";
import assert from "node:assert/strict";
import {
  buildPriceHistory,
  buildRetailerOffers,
  fetchAll,
  findActivePriceDrop,
  mapProductListItems,
  selectMonthlyFind,
} from "../lib/data/products.ts";
import type { MonthlyLowestPriceRow } from "../lib/data/products.ts";

function monthlyMap(rows: MonthlyLowestPriceRow[]) {
  return new Map(rows.map((row) => [row.product_id, row] as const));
}

// --- Forsidelistens mapping og payload ---------------------------------

test("Forsidelisten filtrerer prisløse produkter og konverterer volumen", () => {
  const products = [
    {
      id: "p1",
      slug: "rom-700",
      name: "Rom 700",
      brand: "Brand",
      volume_ml: 700,
      category: "Rom",
      country: "Jamaica",
      image_url: null,
      description: "Rå beskrivelse må ikke lække",
    },
    {
      id: "p2",
      slug: "rom-ukendt",
      name: "Rom ukendt",
      brand: null,
      volume_ml: null,
      category: null,
      country: null,
      image_url: null,
    },
    {
      id: "p3",
      slug: "uden-pris",
      name: "Uden pris",
      brand: "Brand",
      volume_ml: 500,
      category: "Rom",
      country: null,
      image_url: null,
    },
    {
      id: "p4",
      slug: "rom-afrunding",
      name: "Rom afrunding",
      brand: "Brand",
      volume_ml: 705,
      category: "Rom",
      country: null,
      image_url: null,
    },
  ];
  const prices = [
    { product_id: "p1", lowest_price: 299, highest_price: 399, retailer_count: 2 },
    { product_id: "p2", lowest_price: 199, highest_price: 199, retailer_count: 1 },
    { product_id: "p4", lowest_price: 249, highest_price: 249, retailer_count: 1 },
  ];

  const result = mapProductListItems(products, prices);

  assert.deepEqual(
    result.map((product) => ({ id: product.id, volume_cl: product.volume_cl })),
    [
      { id: "p1", volume_cl: 70 },
      { id: "p2", volume_cl: null },
      { id: "p4", volume_cl: 71 },
    ],
  );
  assert.equal(result.some((product) => product.id === "p3"), false);
  assert.equal(result[0].lowestPrice, 299);
  assert.equal(result[0].highestPrice, 399);
  assert.equal(result[0].retailerCount, 2);
});

test("Forsidelistens payload indeholder kun ProductListItem-felter", () => {
  const result = mapProductListItems(
    [
      {
        id: "p1",
        slug: "rom",
        name: "Rom",
        brand: "Brand",
        volume_ml: 700,
        category: "Rom",
        country: "Cuba",
        image_url: "https://img.example/rom.jpg",
        description: "Hemmelig rå tekst",
      },
    ],
    [
      { product_id: "p1", lowest_price: 300, highest_price: 350, retailer_count: 2 },
    ],
  );

  assert.deepEqual(Object.keys(result[0]).sort(), [
    "brand",
    "category",
    "country",
    "highestPrice",
    "id",
    "image_url",
    "lowestPrice",
    "name",
    "retailerCount",
    "slug",
    "volume_cl",
  ]);
  assert.equal("volume_ml" in result[0], false);
  assert.equal("description" in result[0], false);
});

// --- Produktsidens offers og prishistorik -------------------------------

test("Offers har kun lager og pris, sorteres stigende og har navne-fallback", () => {
  const links = [
    {
      id: "link-a",
      product_url: "https://a.example/rom",
      retailers: { name: "Forhandler A", logo_url: null },
    },
    {
      id: "link-b",
      product_url: "https://b.example/rom",
      retailers: { name: "Forhandler B", logo_url: null },
    },
    {
      id: "link-c",
      product_url: "https://c.example/rom",
      retailers: null,
    },
    {
      id: "link-d",
      product_url: "https://d.example/rom",
      retailers: { name: "Forhandler D", logo_url: null },
    },
    {
      id: "link-e",
      product_url: "https://e.example/rom",
      retailers: null,
    },
    {
      id: "link-f",
      product_url: "https://f.example/rom",
      retailers: { name: "Forhandler F", logo_url: null },
    },
  ];
  const latestPrices = [
    { link_id: "link-a", price: 399, in_stock: true, scraped_at: "2026-12-30" },
    { link_id: "link-b", price: 299, in_stock: true, scraped_at: "2026-12-30" },
    { link_id: "link-c", price: 199, in_stock: false, scraped_at: "2026-12-30" },
    { link_id: "link-d", price: null, in_stock: true, scraped_at: "2026-12-30" },
    { link_id: "link-e", price: 250, in_stock: true, scraped_at: "2026-12-30" },
  ];

  const offers = buildRetailerOffers(links, latestPrices);

  assert.deepEqual(offers.map((offer) => offer.linkId), [
    "link-e",
    "link-b",
    "link-a",
  ]);
  assert.deepEqual(offers.map((offer) => offer.price), [250, 299, 399]);
  assert.equal(offers[0].retailerName, "Ukendt forhandler");
  assert.equal(offers.some((offer) => offer.linkId === "link-c"), false);
  assert.equal(offers.some((offer) => offer.linkId === "link-d"), false);
  assert.equal(offers.some((offer) => offer.linkId === "link-f"), false);
});

test("Prishistorik beholder udsolgte links og håndterer ukendte forhandlere", () => {
  const links = [
    {
      id: "active",
      product_url: "https://active.example/rom",
      retailers: { name: "Aktiv forhandler", logo_url: null },
    },
    {
      id: "sold-out",
      product_url: "https://sold-out.example/rom",
      retailers: null,
    },
  ];
  const latestPrices = [
    { link_id: "sold-out", price: 250, in_stock: false, scraped_at: "2026-12-30" },
  ];

  assert.deepEqual(buildRetailerOffers(links, latestPrices), []);

  const history = buildPriceHistory(
    [
      { link_id: "active", price: 300, scraped_at: "2026-01-01" },
      { link_id: "sold-out", price: 250, scraped_at: "2026-01-02" },
      { link_id: "unknown", price: 200, scraped_at: "2026-01-03" },
    ],
    links,
  );

  assert.equal(history.length, 3);
  assert.deepEqual(history.map((row) => row.retailerName), [
    "Aktiv forhandler",
    "Ukendt",
    "Ukendt",
  ]);
  assert.equal(history[1].price, 250);
  assert.equal(history[1].scrapedAt, "2026-01-02");
});

// --- Månedens fund -------------------------------------------------------

test("Månedens fund vælger største aktive prisfald og ignorerer udsolgte", () => {
  const lowest = monthlyMap([
    { product_id: "a", lowest_price: 300, retailer_count: 1 },
    { product_id: "b", lowest_price: 450, retailer_count: 2 },
  ]);
  const drops = [
    { product_id: "a", best_price_drop_pct: 10 },
    { product_id: "udsolgt", best_price_drop_pct: 90 },
    { product_id: "b", best_price_drop_pct: 39.6 },
    { product_id: "a", best_price_drop_pct: 30 },
    { product_id: null, best_price_drop_pct: 100 },
  ];

  const candidate = findActivePriceDrop(drops, lowest);

  assert.equal(candidate?.product_id, "b");
  assert.deepEqual(selectMonthlyFind(lowest, candidate), {
    productId: "b",
    lowestPrice: 450,
    editorialLine: "Prisen er faldet 40% siden sidste prischeck",
  });
  assert.equal(
    findActivePriceDrop(
      [{ product_id: "udsolgt", best_price_drop_pct: 90 }],
      lowest,
    ),
    null,
  );
});

test("Monthly Find-fallback vælger flest forhandlere og derefter laveste pris", () => {
  const lowest = monthlyMap([
    { product_id: "a", lowest_price: 500, retailer_count: 2 },
    { product_id: "b", lowest_price: 700, retailer_count: 3 },
    { product_id: "c", lowest_price: 600, retailer_count: 3 },
  ]);

  assert.deepEqual(selectMonthlyFind(lowest, null), {
    productId: "c",
    lowestPrice: 600,
    editorialLine: "Bedste pris sammenlignet mellem 3 forhandlere",
  });
});

test("Monthly Find-fallback har korrekt linje for én forhandler og tomt katalog", () => {
  const single = monthlyMap([
    { product_id: "single", lowest_price: 249, retailer_count: 1 },
  ]);

  assert.deepEqual(selectMonthlyFind(single, null), {
    productId: "single",
    lowestPrice: 249,
    editorialLine: "Bedste pris fundet i kataloget lige nu",
  });
  assert.equal(
    selectMonthlyFind(new Map<string, MonthlyLowestPriceRow>(), null),
    null,
  );
});

// --- Paginering ----------------------------------------------------------

test("fetchAll henter 2.500 rækker over præcis tre range-kald", async () => {
  const rows = Array.from({ length: 2500 }, (_, index) => ({ id: index }));
  const ranges: Array<[number, number]> = [];
  const supabase = {
    from(table: string) {
      assert.equal(table, "products");
      return {
        select(select: string) {
          assert.equal(select, "id");
          return {
            order(order: string) {
              assert.equal(order, "id");
              return {
                async range(from: number, to: number) {
                  ranges.push([from, to]);
                  return { data: rows.slice(from, to + 1), error: null };
                },
              };
            },
          };
        },
      };
    },
  };

  const result = await fetchAll(supabase, "products", "id", "id");

  assert.equal(result.length, 2500);
  assert.equal(result[0].id, 0);
  assert.equal(result[2499].id, 2499);
  assert.deepEqual(ranges, [
    [0, 999],
    [1000, 1999],
    [2000, 2999],
  ]);
});
