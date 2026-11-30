import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  images: {
    // Produktbilleder kommer kun fra disse domæner (udtrukket af
    // import-SQL-filerne pr. 2026-11-30). Ved ny butik: tilføj domænet
    // her ELLER lad bild-URL håndteres af next/image-unoptimized.
    // NB: Rombo = Shopify CDN, Whiskyeksperten = Cloudfront,
    // Vin Med Mere = sfstatic.io, Føtex = Salling Group assets.
    remotePatterns: [
      { protocol: "https", hostname: "www.uhrskov-vine.dk" },
      { protocol: "https", hostname: "www.juuls.dk" },
      { protocol: "https", hostname: "spitus.dk" },
      { protocol: "https", hostname: "www.whiskyeksperten.dk" },
      { protocol: "https", hostname: "d2yq4iactkdrix.cloudfront.net" },
      { protocol: "https", hostname: "rombo.dk" },
      { protocol: "https", hostname: "cdn.shopify.com" },
      { protocol: "https", hostname: "www.kokkensvinhus.dk" },
      { protocol: "https", hostname: "www.hjhansen-vin.dk" },
      { protocol: "https", hostname: "www.foetex.dk" },
      { protocol: "https", hostname: "digitalassets.sallinggroup.com" },
      { protocol: "https", hostname: "vinmedmere.dk" },
      { protocol: "https", hostname: "shop14539.sfstatic.io" },
    ],
    // AVIF først (mindste filer, bred browserunderstøttelse), WebP som fallback.
    formats: ["image/avif", "image/webp"],
    // Produktfotos har begrænset detaljerigdom (flasker mod hvid baggrund),
    // så kvalitet 70 er nok og sparer markant i filstørrelse.
    // NB: Next.js 16 kræver qualities-allowlist; selve kvaliteten
    // sættes som quality-prop på de enkelte <Image>-komponenter.
    qualities: [70],
    // Forhandlerbilleder ændrer sig sjældent - lad CDN'et cache dem længe
    // (31 dage), så optimizeren ikke skal transformere samme kilde igen.
    minimumCacheTTL: 2678400,
  },
};

export default nextConfig;
