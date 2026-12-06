import { getCatalogStats, getMonthlyFind } from "@/lib/data/products";
import HomeClient from "./HomeClient";

// Priser opdateres månedligt → cach siden i 1 time (ISR).
// Efter hver scraping-runde deployes ny version og cachen fornys automatisk.
export const revalidate = 3600;

export default async function Home() {
  // Produkt-kataloget hentes NU af browseren via /api/katalog efter første
  // rendering, så HTML-dokumentet forbliver lille (~50 KB i stedet for 1,4 MB).
  const [monthlyFind, catalogStats] = await Promise.all([
    getMonthlyFind(),
    getCatalogStats(),
  ]);

  return (
    <HomeClient
      monthlyFind={monthlyFind}
      catalogStats={catalogStats}
    />
  );
}
