import { getProductListWithLowestPrice } from "@/lib/data/products";

/**
 * Katalog-JSON til forsiden: hentes af browseren EFTER første rendering,
 * så HTML-dokumentet ikke skal indeholde alle ~2.900 produkter.
 * Caches 1 time på samme måde som siderne (priser opdateres månedligt).
 */
export const revalidate = 3600;

export async function GET() {
  const products = await getProductListWithLowestPrice();
  return Response.json(products, {
    headers: {
      // Browser + CDN må gemme kataloget i 1 time (priser ændres kun månedligt).
      // Gør tilbage-nav fra PDP øjeblikkeligt, da svaret kommer fra lokal cache.
      "Cache-Control": "public, max-age=3600, stale-while-revalidate=86400",
    },
  });
}
