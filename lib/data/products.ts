import { createClient } from "@/lib/supabase/server";

export interface ProductListItem {
  id: string;
  slug: string;
  name: string;
  brand: string | null;
  volume_cl: number | null;
  category: string | null;
  country: string | null;
  image_url: string | null;
  lowestPrice: number;
  highestPrice: number;
  retailerCount: number;
}

// Hjælpefunktion til at hente ALLE rækker ved paginering med .range()
async function fetchAll(
  supabase: any,
  table: string,
  select: string,
  order: string,
): Promise<any[]> {
  const PAGE = 1000; // præcis under serverens db-max-rows loft
  let from = 0,
    all: any[] = [];
  while (true) {
    const { data, error } = await supabase
      .from(table)
      .select(select)
      .order(order)
      .range(from, from + PAGE - 1);
    if (error) throw error;
    all.push(...data);
    if (data.length < PAGE) return all; // sidste side — ikke flere rækker
    from += PAGE;
  }
}

// Forsidedata: kun produkter der reelt har en aktuel pris hos mindst én
// forhandler. Starter fra `product_lowest_prices` (ikke `products`), da
// viewets almindelige join mod product_retailer_links/latest_prices
// automatisk udelukker produkter uden pris — de skal aldrig vises på
// forsiden, så filtreringen skal ske i databasen, ikke i frontend.
export async function getProductListWithLowestPrice(): Promise<
  ProductListItem[]
> {
  const supabase = await createClient();

  // Hent produkter og priser PARALLELT (Promise.all) — de to tabeller er
  // uafhængige, så det halverer ventetiden ved kold cache (8 sekventielle
  // Supabase-requests blev til 2 parallelle kæder à 4).
  const [productsData, pricesData] = await Promise.all([
    fetchAll(
      supabase,
      "products",
      "id, name, slug, brand, volume_ml, category, country, image_url",
      "name",
    ),
    fetchAll(
      supabase,
      "product_lowest_prices",
      "product_id, lowest_price, highest_price, retailer_count",
      "product_id",
    ),
  ]);

  // Create a map of product_id to price info
  const priceMap = new Map<
    string,
    { lowest_price: number; highest_price: number; retailer_count: number }
  >();
  (pricesData ?? []).forEach((price) => {
    priceMap.set(price.product_id, {
      lowest_price: price.lowest_price,
      highest_price: price.highest_price,
      retailer_count: price.retailer_count,
    });
  });

  // Map products to ProductListItem — KUN de felter forsiden bruger.
  // Intet spread af rå produkt-rækken: payload holdes lille (volume_ml
  // og andre kolonner sendes ALDRIG til klienten — ~3.500 rækker).
  const result = (productsData ?? [])
    .filter((product) => priceMap.has(product.id))
    .map((product) => {
      const priceInfo = priceMap.get(product.id)!;
      return {
        id: product.id,
        slug: product.slug,
        name: product.name,
        brand: product.brand,
        volume_cl:
          product.volume_ml !== null ? Math.round(product.volume_ml / 10) : null,
        category: product.category,
        country: product.country ?? null,
        image_url: product.image_url,
        lowestPrice: priceInfo.lowest_price,
        highestPrice: priceInfo.highest_price,
        retailerCount: priceInfo.retailer_count,
      };
    });

  return result;
}

export interface MonthlyFind {
  productId: string;
  slug: string;
  name: string;
  imageUrl: string | null;
  lowestPrice: number;
  editorialLine: string;
}

// "Månedens fund": produktet med størst procentvist prisfald siden forrige
// scrape. Falder tilbage til produktet med flest forhandlere (bedst
// datadækning) når der endnu ikke findes prishistorik at sammenligne med,
// så modulet aldrig står tomt så længe mindst ét produkt har en pris.
export async function getMonthlyFind(): Promise<MonthlyFind | null> {
  const supabase = await createClient();

  // Hent ALLE laveste priser via paginering — PostgREST klipper ellers
  // ved db-max-rows-loftet (1.000), og fallback-udvælgelsen (flest
  // forhandlere) ville så kun ske blandt et vilkårligt udsnit.
  const lowestPrices = await fetchAll(
    supabase,
    "product_lowest_prices",
    "product_id, lowest_price, retailer_count",
    "product_id",
  );

  const lowestByProductId = new Map(
    lowestPrices.map((row) => [row.product_id, row]),
  );

  let productId: string | null = null;
  let lowestPrice = 0;
  let editorialLine = "";

  // Prisfald er allerede sorteret faldende, så vi kan paginere og stoppe
  // ved den første kandidat der stadig har en aktuel pris (kan være
  // udsolgt alle steder siden faldet blev målt). Uden paginering kunne
  // det reelt bedste fald ligge over 1.000-række-loftet og mises.
  const PAGE = 1000; // præcis under serverens db-max-rows loft
  let dropCandidate:
    | { product_id: string | null; best_price_drop_pct: number | null }
    | null = null;
  for (let from = 0; !dropCandidate; from += PAGE) {
    const { data: drops, error: dropsError } = await supabase
      .from("product_price_drops")
      .select("product_id, best_price_drop_pct")
      .gt("best_price_drop_pct", 0)
      .order("best_price_drop_pct", { ascending: false })
      .range(from, from + PAGE - 1);
    if (dropsError) throw dropsError;
    const rows = drops ?? [];
    dropCandidate =
      rows.find(
        (drop) =>
          drop.product_id !== null &&
          lowestByProductId.has(drop.product_id),
      ) ?? null;
    if (rows.length < PAGE) break; // sidste side — ikke flere rækker
  }

  if (dropCandidate?.product_id) {
    const lowest = lowestByProductId.get(dropCandidate.product_id)!;
    productId = dropCandidate.product_id;
    lowestPrice = lowest.lowest_price ?? 0;
    editorialLine = `Prisen er faldet ${Math.round(dropCandidate.best_price_drop_pct ?? 0)}% siden sidste prischeck`;
  } else {
    const fallback = [...lowestByProductId.values()].sort(
      (a, b) =>
        (b.retailer_count ?? 0) - (a.retailer_count ?? 0) ||
        (a.lowest_price ?? 0) - (b.lowest_price ?? 0),
    )[0];
    if (fallback) {
      productId = fallback.product_id;
      lowestPrice = fallback.lowest_price ?? 0;
      editorialLine =
        (fallback.retailer_count ?? 0) > 1
          ? `Bedste pris sammenlignet mellem ${fallback.retailer_count} forhandlere`
          : "Bedste pris fundet i kataloget lige nu";
    }
  }

  if (!productId) return null;

  const { data: product, error: productError } = await supabase
    .from("products")
    .select("id, name, slug, image_url")
    .eq("id", productId)
    .maybeSingle();

  if (productError) throw productError;
  if (!product) return null;

  return {
    productId: product.id,
    slug: product.slug,
    name: product.name,
    imageUrl: product.image_url,
    lowestPrice,
    editorialLine,
  };
}

export interface CatalogStats {
  productCount: number;
  retailerCount: number;
}

// Infolinje under "Månedens fund": samlet dækning på tværs af hele katalogget.
export async function getCatalogStats(): Promise<CatalogStats> {
  const supabase = await createClient();

  const { data, error } = await supabase
    .from("catalog_stats")
    .select("*")
    .maybeSingle();

  if (error) throw error;

  return {
    productCount: data?.product_count ?? 0,
    retailerCount: data?.retailer_count ?? 0,
  };
}

// Sitemap: produkter til app/sitemap.ts. Kun produkter med en aktuel
// pris (product_lowest_prices-viewet udelukker automatisk udsolgte alle
// steder). Matcher altså det, forsiden faktisk linker til.
export async function getSitemapProducts(): Promise<
  Array<{ product_id: string; slug: string }>
> {
  const supabase = await createClient();
  const [products, priced] = await Promise.all([
    fetchAll(supabase, "products", "id, slug", "id"),
    fetchAll(supabase, "product_lowest_prices", "product_id", "product_id"),
  ]);
  const pricedIds = new Set(priced.map((row) => row.product_id));
  return products
    .filter((product) => pricedIds.has(product.id))
    .map((product) => ({ product_id: product.id, slug: product.slug }));
}

export interface RetailerOffer {
  linkId: string;
  retailerName: string;
  retailerLogoUrl: string | null;
  productUrl: string;
  price: number | null;
  inStock: boolean | null;
  scrapedAt: string | null;
}

export interface PriceHistoryPoint {
  scrapedAt: string;
  retailerName: string;
  price: number;
}

export interface ProductDetail {
  id: string;
  slug: string;
  name: string;
  brand: string | null;
  volume_cl: number | null;
  abv: number | null;
  category: string | null;
  country: string | null;
  image_url: string | null;
  description: string | null;
  offers: RetailerOffer[];
  priceHistory: PriceHistoryPoint[];
}

// Produktsidedata: stamdata, aktuel pris pr. forhandler og fuld
// prishistorik (til grafen) for alle forhandlerens links til produktet.
// Slås op via pretty URL-slug (se migration 20261128153000_add_product_slug).
export async function getProductDetail(
  slug: string,
): Promise<ProductDetail | null> {
  const supabase = await createClient();

  const { data: product, error: productError } = await supabase
    .from("products")
    .select("id, slug, name, brand, volume_ml, abv, category, image_url, description, country")
    .eq("slug", slug)
    .maybeSingle();

  if (productError) throw productError;
  if (!product) return null;

  const description: string | null = product.description ?? null;
  // Links og priser slås stadig op via produkt-id'et (primary key)
  const productId = product.id;

  const { data: links, error: linksError } = await supabase
    .from("product_retailer_links")
    .select("id, product_url, retailers(name, logo_url)")
    .eq("product_id", productId);

  if (linksError) throw linksError;

  const linkIds = (links ?? []).map((link) => link.id);

  const [
    { data: latestPrices, error: latestError },
    { data: priceHistoryRows, error: historyError },
  ] = await Promise.all([
    linkIds.length
      ? supabase.from("latest_prices").select("*").in("link_id", linkIds)
      : Promise.resolve({ data: [] as never[], error: null }),
    linkIds.length
      ? supabase
          .from("prices")
          .select("link_id, price, scraped_at")
          .in("link_id", linkIds)
          .order("scraped_at", { ascending: true })
      : Promise.resolve({ data: [] as never[], error: null }),
  ]);

  // Kast ved databasefejl — ellers viser en midlertidig fejl sig som
  // "udsolgt alle steder" eller en tom prisgraf i stedet for en fejl.
  if (latestError) throw latestError;
  if (historyError) throw historyError;

  const latestByLinkId = new Map(
    (latestPrices ?? []).map((row) => [row.link_id, row]),
  );
  const retailerNameByLinkId = new Map(
    (links ?? []).map((link) => [link.id, link.retailers?.name ?? "Ukendt"]),
  );

  // Filtrer offers: kun in-stock og med pris
  const allOffers: RetailerOffer[] = (links ?? []).map((link) => {
    const latest = latestByLinkId.get(link.id);
    return {
      linkId: link.id,
      retailerName: link.retailers?.name ?? "Ukendt forhandler",
      retailerLogoUrl: link.retailers?.logo_url ?? null,
      productUrl: link.product_url,
      price: latest?.price ?? null,
      inStock: latest?.in_stock ?? null,
      scrapedAt: latest?.scraped_at ?? null,
    };
  });

  // Filtrer til kun offers med inStock === true og price !== null
  const offers: RetailerOffer[] = allOffers
    .filter((offer) => offer.inStock === true && offer.price !== null)
    .sort((a, b) => (a.price ?? 0) - (b.price ?? 0));

  // Prishistorik indeholder ALLE links (ogsaa dem der nu er udsolgt)
  const priceHistory: PriceHistoryPoint[] = (priceHistoryRows ?? []).map(
    (row) => ({
      scrapedAt: row.scraped_at,
      retailerName: retailerNameByLinkId.get(row.link_id) ?? "Ukendt",
      price: row.price,
    }),
  );

  // Konstruer return objektet med korrekte typer
  const result: ProductDetail = {
    id: product.id,
    slug: product.slug,
    name: product.name,
    brand: product.brand,
    volume_cl: product.volume_ml !== null ? Math.round(product.volume_ml / 10) : null,
    abv: product.abv,
    category: product.category,
    country: (product as { country?: string | null }).country ?? null,
    image_url: product.image_url,
    description,
    offers,
    priceHistory,
  };

  return result;
}
