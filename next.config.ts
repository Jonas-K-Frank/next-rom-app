import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  images: {
    // KVOTA (2026-12-12): Vercel Hobby har kun 5.000 image-
    // transformations/mdr — overskrides det fejler ALLE <Image>.
    // Derfor optimerer vi SELV lokalt (scripts/optimize_images.py:
    // Pillow → 640px WebP → Supabase Storage CDN), og Vercel skal
    // ikke røre billederne: unoptimized serverer de præ-optimerede
    // filer direkte uden transformationsomkostninger.
    unoptimized: true,
    // Produktbilleder kommer kun fra disse domæner — den KOMPLETTE liste
    // er verificeret mod levende database (Supabase, 2026-11-30):
    // SELECT split_part(split_part(image_url,'//',2),'/',1), COUNT(*) ...
    // NB: whisky.dk og rombo/spitus importeredes med "tidligere filer",
    // som ikke ligger i scripts/import/ — udled aldrig listen derfra igen.
    // Ved ny butik: tilføj domænet her ELLER undlad billede.
    remotePatterns: [
      { protocol: "https", hostname: "*.supabase.co" },
      { protocol: "https", hostname: "www.whisky.dk" },
      { protocol: "https", hostname: "www.uhrskov-vine.dk" },
      { protocol: "https", hostname: "d2yq4iactkdrix.cloudfront.net" },
      { protocol: "https", hostname: "cdn.shopify.com" },
      { protocol: "https", hostname: "www.juuls.dk" },
      { protocol: "https", hostname: "spitus.dk" },
      { protocol: "https", hostname: "www.kokkensvinhus.dk" },
      { protocol: "https", hostname: "mediacache.hjhansen-vin.dk" },
      { protocol: "https", hostname: "digitalassets.sallinggroup.com" },
      { protocol: "https", hostname: "shop14539.sfstatic.io" },
      // 2026-12-06: 2010 Vin & Velsmag (35 billeder, verificeret mod levende DB
      // via split_part-query — levereglen: ALDRIG udledt fra filer)
      { protocol: "https", hostname: "www.vinogvelsmag.dk" },
      // 2026-12-06: Barlife (197 billeder på www.barlife.dk/media/...)
      { protocol: "https", hostname: "www.barlife.dk" },
      // 2026-12-07: Andrup Vin (OSearch-API leverer res.cloudinary.com/dztkmcazb/...)
      { protocol: "https", hostname: "res.cloudinary.com" },
      // 2026-12-12: Etape 2 — Holte Vinlager (item-kort data-srcset) og
      // Vinkyperen (JSON-LD image + /media/iopt/catalog/...)
      { protocol: "https", hostname: "www.fotoagent.dk" },
      { protocol: "https", hostname: "vinkyperen.dk" },
      // 2026-12-12: Etape 2 resten — verificeret mod levende DB (split_part-query):
      // Kjær & Sommerfeldt (cdn), Havnens Vin, LG Whisky, Silkevin (shop83220)
      // og Vinen og Co (shop74563).
      { protocol: "https", hostname: "cdn.kjaersommerfeldt.dk" },
      { protocol: "https", hostname: "havnens-vin.dk" },
      { protocol: "https", hostname: "lgwhisky.dk" },
      { protocol: "https", hostname: "shop83220.sfstatic.io" },
      { protocol: "https", hostname: "shop74563.sfstatic.io" },
      // 2026-12-12: Supervin (Magento-API leverer relative /media/-stier;
      // domæne sat på via UPDATE i Supabase, verificeret mod scraper supervin.py)
      { protocol: "https", hostname: "www.supervin.dk" },
      { protocol: "https", hostname: "supervin.dk" },
      // 2026-12-12: Rombo.dk (Patridom XO Cask) — Rombo er skiftet Magento→Shopify,
      // billeder serveres fra rombo.dk/cdn/shop/files/...
      { protocol: "https", hostname: "rombo.dk" },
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
  // 301-redirects: gamle produktslugs der døde ved fusionsrunder 5-6
  // (2026-12-07/12), Google havde allerede indekseret URL'erne (GSC
  // 404-rapport 2026-12-14). Taber-produkternes indhold lever videre i
  // de kanoniske produkter — redirect bevarer linkværdien og lærer Google
  // den nye adresse ÉN gang. Ved nye fusionsrunder: tilføj taber-slugs her.
  async redirects() {
    return [
      {
        // Clément Rhum Blanc-fusion 2026-12-14 (taber: Uhrskov-rækken,
        // NULL-volumen; keeper: Whisky.dks Premiere Canne)
        source: "/produkt/clement-rhum-blanc-agricole-martinique",
        destination: "/produkt/clement-premiere-canne-rhum-agricole-martinique-hvid-rom",
        permanent: true,
      },
      {
        source: "/produkt/havana-club-anejo-7-anos",
        destination: "/produkt/havana-club-7-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/havana-club-7-years",
        destination: "/produkt/havana-club-7-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/naga-rom-anggur-edition",
        destination: "/produkt/naga-anggur-edition",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-enmore-1993-rare-collection",
        destination: "/produkt/el-dorado-rare-rum-collection-enmore-1993",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-5-ar-anejo-reserva-especial-panama-rom",
        destination: "/produkt/abuelo-anejo-reserva-especial-5-ar-panama-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-numero-15-reserva-especial",
        destination: "/produkt/millonario-15-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-meticho-chocolate-toffee",
        destination: "/produkt/meticho-chocolate-toffee-rum-spirit",
        permanent: true,
      },
      {
        source: "/produkt/myers-s-original-dark",
        destination: "/produkt/myers-s-original-dark-rum",
        permanent: true,
      },
      {
        source: "/produkt/navy-island-jamaica-xo-reserve",
        destination: "/produkt/navy-island-jamaica-rum-xo-reserve",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-xo-reserva-especial-peru",
        destination: "/produkt/ron-millonario-xo-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-rum-10-aniversario-reserva",
        destination: "/produkt/ron-millonario-10-aniversario-reserva-especial-peru-rom",
        permanent: true,
      },
      // GSC-validering 2026-12-18: de 7 "Mislykkedes"-URL'er.
      // Chairman's Reserve har en reel side uden -1-suffikset; de øvrige
      // produkter findes ikke længere og sendes til forsiden.
      {
        source: "/produkt/chairman-s-reserve-1",
        destination: "/produkt/chairman-s-reserve",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-guatemala-xo-20th-anniversary-edition-1",
        destination: "/",
        permanent: true,
      },
      {
        source: "/produkt/karukera-l-expression-2008",
        destination: "/",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-15-ar-guyana-rom",
        destination: "/",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-port-morant-1999-guyana-rom",
        destination: "/",
        permanent: true,
      },
      {
        source: "/produkt/patridom-gaveaeske",
        destination: "/",
        permanent: true,
      },
      {
        source: "/produkt/infernal-club-sunrise",
        destination: "/",
        permanent: true,
      },
    ];
  },
};

export default nextConfig;
