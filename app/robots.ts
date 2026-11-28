import type { MetadataRoute } from "next";

// robots.txt: Alle crawlers er velkomme nu, hvor det rigtige domæne
// (romkataloget.dk) er koblet på.
//
// NB: Sørg for at NEXT_PUBLIC_SITE_URL er sat til https://romkataloget.dk
// i Vercel-miljøet, så robots.txt og sitemap peger på det rigtige domæne.
// Derefter: Indsend sitemapet i Google Search Console.

const SITE =
  process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: {
      userAgent: "*",
      allow: "/",
    },
    sitemap: `${SITE}/sitemap.xml`,
  };
}
