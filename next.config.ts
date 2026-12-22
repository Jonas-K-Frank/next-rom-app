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
      // 2026-12-20: Etape 3 — verificeret mod levende DB (split_part-query):
      // Gila Vin (WooCommerce /wp-content), Glud Vin (Odoo /web/image — NB www!),
      // Vordingborg Vinhandel (JetWoo /wp-content).
      { protocol: "https", hostname: "gilavin.dk" },
      { protocol: "https", hostname: "www.gludvin.dk" },
      { protocol: "https", hostname: "vordingborgvinhandel.dk" },
      // 2026-12-20: Hr. Skov (Magento /media/iopt/catalog — samme iopt-mønster
      // som Vinkyperen)
      { protocol: "https", hostname: "www.hrskov.dk" },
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
      // Fusionsrunde 7 (2026-12-19): NULL-volumen-kandidatsweep, 86 tabere
      // fusioneret ind i 75 keepere. NB: kun 82 taber-slugs var gemt inden
      // sletning; 4 mangler (bl.a. Admiral Rodney-taberen) og tilføjes via
      // GSC 404-rapport, når de eventuelt dukker op.
      {
        source: "/produkt/ron-cristobal-santa-maria-vintage-2009",
        destination: "/produkt/1423-ron-cristobal-santa-maria-vintage-2009",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-black-barrel-navy-spiced-rum",
        destination: "/produkt/a-h-riise-black-barrel-navy-spiced-mork-romflaske-med-tondeformet-design-black-barrel-navy-spiced-krydret-rom-med-eksklusivt-look-a-h-riise-black-barrel-spiced-navy-rom-med-noter-af-mokka-og-julekrydderi",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-non-plus-ultra-very-rare-i-den-ikoniske-facetterede-glaskaraffel-fra-havnens-vin",
        destination: "/produkt/a-h-riise-non-plus-ultra-very-rare",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-signature-master-blender-collection-i-en-unik-facetteret-glaskaraffel-med-master-blendets-signatur-fra-havnens-vin",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-signatur-master-blender-collection",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-signature-master-blender-collection",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-signatur-master-blender-collection",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-centuria-reserva-de-la-familia-solera-rum-30-ar",
        destination: "/produkt/abuelo-30-ar-centuria-reserva-de-la-familia-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-centuria-reserva-de-la-familia-solera-30-ar",
        destination: "/produkt/abuelo-30-ar-centuria-reserva-de-la-familia-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-abuelo-centuria-reserva-de-la-familia-solera-rum-30-ar",
        destination: "/produkt/abuelo-30-ar-centuria-reserva-de-la-familia-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xii-anos-three-angels",
        destination: "/produkt/abuelo-xii-three-angels-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xv-15-ars-tawny-port-cask-finish",
        destination: "/produkt/abuelo-xv-15-ar-tawny-port-cask-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xv-finish-collection-oloroso",
        destination: "/produkt/abuelo-xv-finish-collection-oloroso-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-15-ars-black-river-casks-rum",
        destination: "/produkt/appleton-estate-15-ar-black-river-casks",
        permanent: true,
      },
      {
        source: "/produkt/bacardi-reserva-ocho-8-ars-rom",
        destination: "/produkt/bacardi-reserva-8-ar-reserva-ocho",
        permanent: true,
      },
      {
        source: "/produkt/belize-2007-rum-15yo-single-cask-bellamy-s-reserve",
        destination: "/produkt/bellamy-s-reserve-rum-belize-2007-rum-15yo-single-cask",
        permanent: true,
      },
      {
        source: "/produkt/jamaica-clarendon-2007-rum-15yo-single-cask-bellamy-s-reserve",
        destination: "/produkt/bellamy-s-reserve-rum-jamaica-claredon-2007-rum-15yo-single-cask",
        permanent: true,
      },
      {
        source: "/produkt/nega-fulo-cachaca",
        destination: "/produkt/cachaca-nega-fulo",
        permanent: true,
      },
      {
        source: "/produkt/cashcane-saloon-cask-rum-6-ar",
        destination: "/produkt/cashcane-6-8-ar-saloon-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/clement-rhum-vieux-agricole-xo-2",
        destination: "/produkt/clement-rhum-vieux-agricole-xo",
        permanent: true,
      },
      {
        source: "/produkt/latino-compagnie-des-indes-rum-5-ar",
        destination: "/produkt/compagnie-des-indes-latino-5-ar",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-batch-kettle-distillery-collection-no-1",
        destination: "/produkt/diplomatico-distillery-collection-n-1-batch-kettle",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-distillery-collection-batch-no-1-kettle-rum",
        destination: "/produkt/diplomatico-distillery-collection-n-1-batch-kettle",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-distillery-collection-no-2-barbet-rum",
        destination: "/produkt/diplomatico-distillery-collection-n-2-barbet",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-single-vintage-2008-rom",
        destination: "/produkt/diplomatico-single-vintage-2008",
        permanent: true,
      },
      {
        source: "/produkt/dos-maderas-luxus-barbados-guyana-blended-rom-10-5-ar",
        destination: "/produkt/dos-maderas-luxus-10-5-ar-barbados-guyana-blended-rom",
        permanent: true,
      },
      {
        source: "/produkt/el-ron-prohibido-reserva-solera-22",
        destination: "/produkt/el-ron-prohibido-reserva-22-ar-solera",
        permanent: true,
      },
      {
        source: "/produkt/el-ron-prohibido-12-ar-solera-rom",
        destination: "/produkt/el-ron-prohibido-solera-12-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-1753-pure-single-jamaican-rum",
        destination: "/produkt/hampden-estate-1753-pure-single-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-hlcf-overproof-rum-i-gaveaeske-m-2-glas",
        destination: "/produkt/hampden-estate-hlcf-overproof-gaveaeske-med-2-glas",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-pure-single-jamaican-rum",
        destination: "/produkt/hampden-estate-pagos-jamaica-pure-single-rom",
        permanent: true,
      },
      {
        source: "/produkt/ips-2-barbados-rum-2025-infernal-personal-selection",
        destination: "/produkt/infernal-rum-ips-2-infernal-personal-selection-barbados-infernal-rom",
        permanent: true,
      },
      {
        source: "/produkt/kirk-sweeney-rum-gran-reserva-2",
        destination: "/produkt/kirk-sweeney-gran-reserva-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/kirk-sweeney-rum-gran-reserva",
        destination: "/produkt/kirk-sweeney-gran-reserva-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/kirk-sweeney-gran-reserva-den-dominikanske-republik",
        destination: "/produkt/kirk-sweeney-gran-reserva-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/kirk-sweeney-rum-reserva-2",
        destination: "/produkt/kirk-sweeney-rum-reserva",
        permanent: true,
      },
      {
        source: "/produkt/kirk-sweeney-rum-gran-reserva-superior-2",
        destination: "/produkt/kirk-and-sweeney-gran-reserva-superior-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-xo-reserva-especial-rom-magnum",
        destination: "/produkt/magnum-ron-millonario-xo-reserva-especial-peru",
        permanent: true,
      },
      {
        source: "/produkt/jamaica-xo-reserve-rum",
        destination: "/produkt/navy-island-jamaica-rum-xo-reserve",
        permanent: true,
      },
      {
        source: "/produkt/navy-island-xo-reserve-jamaica-rom",
        destination: "/produkt/navy-island-jamaica-rum-xo-reserve",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-non-plus-ultra-very-rare-2",
        destination: "/produkt/old-st-croix-non-plus-ultra-very-rare",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-xo-tribute-reserve",
        destination: "/produkt/old-st-croix-xo-tribute-reserve-eksklusiv-xo-blend-med-chokolade-bergamot-og-tobak",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-xo-reserve-tribute",
        destination: "/produkt/old-st-croix-xo-tribute-reserve-eksklusiv-xo-blend-med-chokolade-bergamot-og-tobak",
        permanent: true,
      },
      {
        source: "/produkt/ron-patridom-xo-limited-edition-cherry-wine-cask-finish",
        destination: "/produkt/patridom-xo-limited-edition-cherry-wine-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/plantation-australia-vintage-2007-limited-edition",
        destination: "/produkt/plantation-australia-2007-vintage-limited-edition",
        permanent: true,
      },
      {
        source: "/produkt/planteray-belize-vintage-collection-2008-terravera-limited-edition",
        destination: "/produkt/planteray-belize-2008-vintage-collection-terravera-limited-edition-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-guatemala-belize-gran-anejo",
        destination: "/produkt/planteray-grand-anejo-guatemala-belize-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-gran-anejo-guatemala-belize-rum",
        destination: "/produkt/planteray-grand-anejo-guatemala-belize-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-barbados-rum-grande-reserve",
        destination: "/produkt/planteray-grande-reserve-barbados-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-jamaica-itp-2000-ping-16-long-pond-distillery",
        destination: "/produkt/planteray-jamaica-long-pond-distillery-itp-ping-16",
        permanent: true,
      },
      {
        source: "/produkt/planteray-navy-rum-mister-fogg",
        destination: "/produkt/planteray-rum-mister-fogg-navy-rum",
        permanent: true,
      },
      {
        source: "/produkt/port-of-caribbean-xo-rum-2",
        destination: "/produkt/port-of-caribbean-xo-rum",
        permanent: true,
      },
      {
        source: "/produkt/providence-2021-dunder-syrup-haitian-white-rum",
        destination: "/produkt/providence-haitian-white-rum-dunder-syrup",
        permanent: true,
      },
      {
        source: "/produkt/pusser-s-british-navy-rum-gunpowder-proof-spiced",
        destination: "/produkt/pussers-gunpowder-proof-spiced-british-navy-rom",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-encanto-13-artisanal-rum",
        destination: "/produkt/quorhum-encanto-13-artisanal-rum-2",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-fundador-30-aniversario-artisanal-rum",
        destination: "/produkt/quorhum-fundador-30-aniversario-artisanal-rum-2",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-origenes-24-artisanal-rum",
        destination: "/produkt/quorhum-origenes-24-artisanal-rum-2",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-terra-nova-16-artisanal-rum",
        destination: "/produkt/quorhum-terra-nova-16-artisanal-rum-2",
        permanent: true,
      },
      {
        source: "/produkt/rammstein-rum-limited-edition-cognac-cask-finish-rum",
        destination: "/produkt/rammstein-rum-cognac-cask-finish-limited-edition",
        permanent: true,
      },
      {
        source: "/produkt/rammstein-rom-limited-4-edition-sauternes-finish",
        destination: "/produkt/rammstein-rum-sauternes-finish-limited-edition-rom",
        permanent: true,
      },
      {
        source: "/produkt/rammstein-rum-limited-edition-sauternes-cask-finish-rum",
        destination: "/produkt/rammstein-rum-sauternes-finish-limited-edition-rom",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-8-dominican-republic-15-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-collectors-series-rum-no-8-dominican-republic",
        permanent: true,
      },
      {
        source: "/produkt/limited-batch-series-panama-21-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-limited-batch-series-panama-21-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-alegre-seleccion-de-familia-xo",
        destination: "/produkt/ron-alegre-xo-seleccion-de-familia",
        permanent: true,
      },
      {
        source: "/produkt/ron-cartavio-12-ar-solera-rom",
        destination: "/produkt/ron-cartavio-solera-12-ar",
        permanent: true,
      },
      {
        source: "/produkt/ron-esclavo-xo-miniature-dominikanske-republik-rom",
        destination: "/produkt/ron-esclavo-miniature-xo-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/matusalem-gran-reserva-23-ars",
        destination: "/produkt/ron-matusalem-gran-reserva-23-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-10th-aniversario-reserva-2",
        destination: "/produkt/ron-millonario-10th-aniversario-reserva",
        permanent: true,
      },
      {
        source: "/produkt/patridom-elixir-de-ron",
        destination: "/produkt/ron-patridom-elixir-de-ron",
        permanent: true,
      },
      {
        source: "/produkt/santiago-de-cuba-ron-extra-anejo-12-ars-rom",
        destination: "/produkt/ron-santiago-de-cuba-12-ar-extra-anejo-cuba-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-santiago-de-cuba-12-ars-extra-anejo-cuba",
        destination: "/produkt/ron-santiago-de-cuba-12-ar-extra-anejo-cuba-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-solera-23",
        destination: "/produkt/ron-zacapa-23-solera",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-edicion-negra-2",
        destination: "/produkt/ron-zacapa-edicion-negra",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-royal-2",
        destination: "/produkt/ron-zacapa-royal",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-demerara-solera-n-14",
        destination: "/produkt/rum-nation-demerara-no-14-solera",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-6-ar-mauritius-triple-cask-rum",
        destination: "/produkt/rum-nation-mauritius-6-ar-triple-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-21-ar-black-decanter-panama",
        destination: "/produkt/rum-nation-panama-21-ar-black-decanter",
        permanent: true,
      },
      {
        source: "/produkt/saint-james-xo-martinique-rhum-agricole-mbws",
        destination: "/produkt/saint-james-xo-rhum-agricole-martinique-rom",
        permanent: true,
      },
      {
        source: "/produkt/santos-dumont-xo-palmira-2",
        destination: "/produkt/santos-dumont-xo-palmira",
        permanent: true,
      },
      {
        source: "/produkt/sbs-origin-jamaica-wph",
        destination: "/produkt/sbs-origin-jamaica-wph-rom",
        permanent: true,
      },
      {
        source: "/produkt/tres-hombres-captains-choice-la-isla-bonita-2017-edition-19-23-ars",
        destination: "/produkt/tres-hombres-2017-edition-19-la-isla-bonita-captains-choice-rom",
        permanent: true,
      },
      {
        source: "/produkt/volbeat-vol-iii",
        destination: "/produkt/volbeat-rum-iii",
        permanent: true,
      },
      {
        source: "/produkt/wagemut-px-cask-barbados-rom",
        destination: "/produkt/wagemut-px-cask-barbados-rom-2",
        permanent: true,
      },
      {
        source: "/produkt/worthy-park-single-estate-reserve-2",
        destination: "/produkt/worthy-park-single-estate-reserve",
        permanent: true,
      },
      {
        source: "/produkt/zafra-rom-master-reserve-21-ar",
        destination: "/produkt/zafra-ron-master-reserve-21-yo",
        permanent: true,
      },
      // Fusionsrunde 7b (2026-12-19): Kj&S-trgm-sweep, 30 tabere / 16 keepere.
      // Alle 30 slugs hentet og verificeret FØR sletning (46-række-tjek) —
      // se scripts/fusion/fusion_round7b_redirects.md.
      {
        source: "/produkt/ypioca-cachaca-prata",
        destination: "/produkt/prata-cachaca",
        permanent: true,
      },
      {
        source: "/produkt/cachaca-ypioca-prata-reserva-fl-70-2",
        destination: "/produkt/prata-cachaca",
        permanent: true,
      },
      {
        source: "/produkt/cachaca-pitu",
        destination: "/produkt/cachaca",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-solera-gran-reserva-2",
        destination: "/produkt/23-solera-gran-reserva",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-centenario-23-sistema-solera-gran-reserva",
        destination: "/produkt/23-solera-gran-reserva",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-gylden-rom-23-gran-reserva",
        destination: "/produkt/23-solera-gran-reserva",
        permanent: true,
      },
      {
        source: "/produkt/a-michler-ron-espero-ultimo-rom",
        destination: "/produkt/ron-espero-ultimo",
        permanent: true,
      },
      {
        source: "/produkt/ron-espero-ultimo-limited-edition",
        destination: "/produkt/ron-espero-ultimo",
        permanent: true,
      },
      {
        source: "/produkt/ron-espero-ultimo-tin-box",
        destination: "/produkt/ron-espero-ultimo",
        permanent: true,
      },
      {
        source: "/produkt/ron-espero-ultimo-i-gavedase",
        destination: "/produkt/ron-espero-ultimo",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-reserva-exclusiva-2",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo-1",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-exclusiva",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo-1",
        permanent: true,
      },
      {
        source: "/produkt/ron-diplomatico-reserva-exclusiva-i-gaveror",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo-1",
        permanent: true,
      },
      {
        source: "/produkt/planteray-xo-20-th-anniversary",
        destination: "/produkt/planteray-plantation-20th-anniversary-xo-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/planteray-xo-20th",
        destination: "/produkt/planteray-plantation-20th-anniversary-xo-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/goslings-151-proof-black-seal-bermuda-black-rum",
        destination: "/produkt/goslings-black-seal-151-proof",
        permanent: true,
      },
      {
        source: "/produkt/goslings-151-proof-rom",
        destination: "/produkt/goslings-black-seal-151-proof",
        permanent: true,
      },
      {
        source: "/produkt/goslings-black-seal-rum",
        destination: "/produkt/black-seal",
        permanent: true,
      },
      {
        source: "/produkt/gosling-s-black-seal-fl-70",
        destination: "/produkt/black-seal",
        permanent: true,
      },
      {
        source: "/produkt/austrian-empire-navy-rum-solera-18",
        destination: "/produkt/navy-rum-solera-18-yo",
        permanent: true,
      },
      {
        source: "/produkt/austrian-empire-navy-rum-18-y-o",
        destination: "/produkt/navy-rum-solera-18-yo",
        permanent: true,
      },
      {
        source: "/produkt/bumbu-original",
        destination: "/produkt/the-original",
        permanent: true,
      },
      {
        source: "/produkt/bumbu-the-original-co-fl-70-2",
        destination: "/produkt/the-original",
        permanent: true,
      },
      {
        source: "/produkt/havana-club-seleccion-de-maestros-2",
        destination: "/produkt/seleccio-de-maestros-rum",
        permanent: true,
      },
      {
        source: "/produkt/1731-fine-rare-guatemala-gran-reserva-rum",
        destination: "/produkt/guatemala-gran-reserva",
        permanent: true,
      },
      {
        source: "/produkt/rocky-island-rom-373-fl-70-2",
        destination: "/produkt/rocky-island-373-oak-aged-rum",
        permanent: true,
      },
      {
        source: "/produkt/pyrat-xo-reserve",
        destination: "/produkt/pyrat-xo-reserve-diplomatic-planters",
        permanent: true,
      },
      {
        source: "/produkt/pyrat-rum-xo-reserve-fl-70-2",
        destination: "/produkt/pyrat-xo-reserve-diplomatic-planters",
        permanent: true,
      },
      {
        source: "/produkt/bacardi-gylden-rom-4-ar",
        destination: "/produkt/bacardi-anejo-cuatro-4-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/etoh-white-rum",
        destination: "/produkt/organic-white-rum",
        permanent: true,
      },
      // Fusionsrunde 8 (2026-12-19): Østerbro-mini, 20 tabere / 15 keepere.
      // Slug-mapping fanget i DB FØR sletning (romkat_redirects_20261219,
      // 20 rækker = komplet). NB: etoh-white-rum var allerede dækket af 7b;
      // zafra-kæden (zafra-rom-master-reserve-21-ar) omdirigeret direkte til
      // ny keeper ovenfor i stedet for via slettet slug.
      {
        source: "/produkt/coloma-15-ar-columbia",
        destination: "/produkt/coloma-15-ar-rum",
        permanent: true,
      },
      {
        source: "/produkt/coloma-8-ar-columbia",
        destination: "/produkt/coloma-8-ar-rum",
        permanent: true,
      },
      {
        source: "/produkt/goslings-black-seal-bermuda-black-rum",
        destination: "/produkt/black-seal",
        permanent: true,
      },
      {
        source: "/produkt/nega-fulo-aguardente-de-cana-cachaca",
        destination: "/produkt/cachaca-nega-fulo",
        permanent: true,
      },
      {
        source: "/produkt/old-pascas-carrabean-white-rum",
        destination: "/produkt/old-pascas-barbados-white",
        permanent: true,
      },
      {
        source: "/produkt/ron-tepuy-destino-rom",
        destination: "/produkt/destino-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-tepuy-monumento-rom",
        destination: "/produkt/monumento-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-tepuy-monumento-venezuela",
        destination: "/produkt/monumento-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-zafra-master-reserve-21-ars",
        destination: "/produkt/zafra-ron-master-reserve-21-yo",
        permanent: true,
      },
      {
        source: "/produkt/san-lino-blanca",
        destination: "/produkt/san-lino-carta-blanca-rom",
        permanent: true,
      },
      {
        source: "/produkt/smugglers-treasure-barbados-rum-2",
        destination: "/produkt/smugglers-treasure-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/smugglers-treasure-forbidden-blend",
        destination: "/produkt/smugglers-treasure-the-forbidden-blend",
        permanent: true,
      },
      {
        source: "/produkt/smugglers-treasure-jamaica-rum-2",
        destination: "/produkt/smugglers-treasure-jamaica-rum",
        permanent: true,
      },
      {
        source: "/produkt/smugglers-treasure-panama-rum-2",
        destination: "/produkt/smugglers-treasure-panama-rum",
        permanent: true,
      },
      {
        source: "/produkt/smugglers-treasure-the-forbidden-blend-2",
        destination: "/produkt/smugglers-treasure-the-forbidden-blend",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-reserve-21-ar",
        destination: "/produkt/zafra-ron-master-reserve-21-yo",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-reserve-21-years",
        destination: "/produkt/zafra-ron-master-reserve-21-yo",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-series-21-ars-rom",
        destination: "/produkt/zafra-ron-master-reserve-21-yo",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-series-30-yo",
        destination: "/produkt/zafra-master-series-30-ars-rom",
        permanent: true,
      },
      // Fusionsrunde 9 (2026-12-20): 156 klynger / 208 tabere, produkter
      // 3.788 -> 3.580. Slug-mapping fanget i DB FOER sletning
      // (romkat_redirects_20261220, 208 raekker; journal:
      // scripts/fusion/fusion_round9_redirects.md). NB: navy-island-jamaica-xo-reserve
      // var allerede daekket af runde 5-6-blokken og er ikke gentaget her.
      {
        source: "/produkt/a-h-riise-black-barrel-premium-navy-spiced",
        destination: "/produkt/a-h-riise-black-barrel-navy-spiced-mork-romflaske-med-tondeformet-design-black-barrel-navy-spiced-krydret-rom-med-eksklusivt-look-a-h-riise-black-barrel-spiced-navy-rom-med-noter-af-mokka-og-julekrydderi",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-kong-haakon-xo-royal-reserve",
        destination: "/produkt/a-h-riise-xo-royal-reserve-kong-haakon",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-non-plus-ultra-black-edition",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-non-plus-ultra-black-edition",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-non-puls-ultra-black-edition",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-non-plus-ultra-black-edition",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-old-st-croix-black-barrel-premium-navy-spiced",
        destination: "/produkt/a-h-riise-black-barrel-navy-spiced-mork-romflaske-med-tondeformet-design-black-barrel-navy-spiced-krydret-rom-med-eksklusivt-look-a-h-riise-black-barrel-spiced-navy-rom-med-noter-af-mokka-og-julekrydderi",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-old-st-croix-black-gem-collection-black-coral",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-black-gem-collection-black-coral",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-old-st-croix-non-plus-ulta-very-rare",
        destination: "/produkt/old-st-croix-non-plus-ultra-very-rare",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-old-st-croix-royal-danish-navy-naval-cadet",
        destination: "/produkt/a-h-riise-royal-danish-navy-naval-cadet",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-the-frigate-jylland",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-the-frigate-jylland",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-x-o-reserve-port-cask",
        destination: "/produkt/a-h-riise-xo-reserve-port-cask-rum",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-12-ar-anejo-gran-reserva-panama-rum",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-7-ar-anejo-panama-rom",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-7-ar-anejo-reserva-superior-panama",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-7-ar-anejo-reserva-superior-rom",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-anejo-gran-reserva-12-ar-panama-rom",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-anejo-reserva-especial-5-y-o",
        destination: "/produkt/ron-abuelo-anejo-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-napoleon-cognac-cask-finish-rum",
        destination: "/produkt/abuelo-xv-finish-collection-napoleon-rom-2",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-oloroso-sherry-cask-finish-rum",
        destination: "/produkt/ron-abuelo-anejo-xv-oloroso-sherry-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-tawny-port-cask-finish-rum",
        destination: "/produkt/abuelo-xv-15-ar-tawny-port-cask-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xii-anos-two-oaks",
        destination: "/produkt/abuelo-xii-two-oaks-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xii-anos-two-oaks-panama-rom",
        destination: "/produkt/abuelo-xii-two-oaks-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xii-three-angels-rom",
        destination: "/produkt/abuelo-xii-anos-three-angels-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xii-two-oaks-panama-rom-1",
        destination: "/produkt/abuelo-xii-two-oaks-rom",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xv-15-ar-oloroso-sherry-cask-finish-rom",
        destination: "/produkt/ron-abuelo-anejo-xv-oloroso-sherry-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-xv-napoleon-cognac-cask-finish",
        destination: "/produkt/abuelo-xv-finish-collection-napoleon-rom-2",
        permanent: true,
      },
      {
        source: "/produkt/adelphi-diamond-2010-13-ar-single-estate-guyana-rum",
        destination: "/produkt/diamond-2010-2023-adelphi-selection-13-ar-single-estate-guyana-rom",
        permanent: true,
      },
      {
        source: "/produkt/appleton-2002-hearts-collection-single-estate-rum-jamaica",
        destination: "/produkt/appleton-estate-hearts-collection-2002-velier-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-12-ars-rare-casks-jamaica-rum",
        destination: "/produkt/appleton-estate-rare-casks-12-ar-blended-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-8-ars-reserve-blend-rom",
        destination: "/produkt/appleton-estate-8-ar-reserve-blend-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/austrian-empire-navy-solera-rum-18-ars",
        destination: "/produkt/navy-rum-solera-18-yo",
        permanent: true,
      },
      {
        source: "/produkt/autentico-nativo-overproof-rum-2",
        destination: "/produkt/autentico-nativo-overproof-rum",
        permanent: true,
      },
      {
        source: "/produkt/bayou-spiced-2",
        destination: "/produkt/bayou-spiced",
        permanent: true,
      },
      {
        source: "/produkt/black-tot-finest-caribbean-rum",
        destination: "/produkt/black-tot-rum-finest-caribbean",
        permanent: true,
      },
      {
        source: "/produkt/black-tot-master-blender-s-reserve-2022-edition-rum",
        destination: "/produkt/black-tot-master-blender-s-reserve-2022",
        permanent: true,
      },
      {
        source: "/produkt/brugal-1888-rom-2",
        destination: "/produkt/brugal-1888-rom",
        permanent: true,
      },
      {
        source: "/produkt/brugal-maestro-reserva",
        destination: "/produkt/brugal-maestro-reserva-rom",
        permanent: true,
      },
      {
        source: "/produkt/cdi-compagnie-des-indes-jamaica-rum-navy-strength",
        destination: "/produkt/compagnie-des-indes-cdi-jamaica-navy-strength",
        permanent: true,
      },
      {
        source: "/produkt/cdi-guyana-armagnac-cask-finish-high-proof",
        destination: "/produkt/cdi-guyana-armagnac-cask-finish-high-proof-denmark",
        permanent: true,
      },
      {
        source: "/produkt/clement-canne-bleue-blanc-agricole",
        destination: "/produkt/clement-blanc-canne-bleue-rhum-agricole",
        permanent: true,
      },
      {
        source: "/produkt/clement-xo-rhum-vieux-agricole-martinique",
        destination: "/produkt/clement-rhum-vieux-agricole-xo-martinique-rom",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-1-imperial-navy-blend-10-11-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-imperial-navy-rom-10-11-ar-collectors-series-rum",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-10-barbados-19-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-collectors-series-rum-10-barbados-rom",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-12-guyana-16-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-collectors-series-rum-12-guyana-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-14-barbados-17-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-collectors-series-rum-14-barbados-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/collectors-series-no-15-jamaica-17-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-collectors-series-rum-15-jamaica-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/compagnie-des-indes-14-ars-guyana-armagnac-cask-finish-rum",
        destination: "/produkt/compagnie-des-indes-guyana-14-ans-armagnac-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/compagnie-des-indes-jamaica-5-ar-navy-strength",
        destination: "/produkt/compagnie-des-indes-cdi-jamaica-navy-strength",
        permanent: true,
      },
      {
        source: "/produkt/compagnie-des-indes-jamaica-5-years",
        destination: "/produkt/compagnie-des-indes-jamaica-5-ar",
        permanent: true,
      },
      {
        source: "/produkt/compagnie-des-indes-pacifico-panama-thailand-6-ars",
        destination: "/produkt/compagnie-des-indes-cdi-pacifico-panama-thailand",
        permanent: true,
      },
      {
        source: "/produkt/compagnie-des-indes-rum-latino-venezuela-4-ars-bourbon-cask",
        destination: "/produkt/cdi-compagnie-des-indes-latino-4-years-rum-venezuela",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-barbet-distillery-collection-no-2",
        destination: "/produkt/diplomatico-distillery-collection-n-2-barbet",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-12-years-fine-old-barbados-rum",
        destination: "/produkt/doorly-s-fine-old-rum-12-yo-barbados",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-14-ars",
        destination: "/produkt/doorly-s-14-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-3-ar-fine-old-white-rum-barbados",
        destination: "/produkt/doorly-s-3-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-3-years-old-fine-old-barbados-white-rum",
        destination: "/produkt/doorly-s-3-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-5-years-old-fine-old-barbados-rum",
        destination: "/produkt/doorly-s-5-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-fine-old-12yo-barbados-rum",
        destination: "/produkt/doorly-s-fine-old-rum-12-yo-barbados",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-fine-old-8-yo-barbados-rum",
        destination: "/produkt/doorly-s-8-ar-fine-old-rum-barbados",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-fine-old-rum-12-yo-barbados-2",
        destination: "/produkt/doorly-s-fine-old-rum-12-yo-barbados",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-fine-old-rum-14-yo-barbados",
        destination: "/produkt/doorly-s-14-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-fine-old-rum-14-yo-barbados-2",
        destination: "/produkt/doorly-s-14-ar-fine-old-barbados-rum",
        permanent: true,
      },
      {
        source: "/produkt/doorly-s-xo-fine-old-rum-barbados-rom",
        destination: "/produkt/doorly-s-xo-fine-old-barbados-rom",
        permanent: true,
      },
      {
        source: "/produkt/edrington-denmark-brugal-maestro-reserva",
        destination: "/produkt/brugal-maestro-reserva-rom",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-12-ars",
        destination: "/produkt/el-dorado-12-ars-2",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-15-ars",
        destination: "/produkt/el-dorado-rum-15-ar",
        permanent: true,
      },
      {
        source: "/produkt/el-ron-prohibido-15-ar-solera",
        destination: "/produkt/el-ron-prohibido-15",
        permanent: true,
      },
      {
        source: "/produkt/el-ron-prohibido-22-ar-solera-rom",
        destination: "/produkt/el-ron-prohibido-reserva-22-ar-solera",
        permanent: true,
      },
      {
        source: "/produkt/el-ron-prohibido-solera-12-rom",
        destination: "/produkt/el-ron-prohibido-12-ar-mexico-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/english-harbour-sherry-cask-rum",
        destination: "/produkt/english-harbour-sherry-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/espero-caribbean-orange",
        destination: "/produkt/espero-caribbean-orange-liqueur",
        permanent: true,
      },
      {
        source: "/produkt/fano-skibsrom-havfruen-4",
        destination: "/produkt/fano-skibsrom-havfruen",
        permanent: true,
      },
      {
        source: "/produkt/fano-skibsrom-havmanden-5",
        destination: "/produkt/fano-skibsrom-havmanden",
        permanent: true,
      },
      {
        source: "/produkt/fano-skibsrom-sohesten-4",
        destination: "/produkt/fano-skibsrom-sohesten",
        permanent: true,
      },
      {
        source: "/produkt/foursquare-indomitas-15-ars-single-blended-rum-foursquare-velier",
        destination: "/produkt/foursquare-15-years-old-indomitas-single-blended-rum",
        permanent: true,
      },
      {
        source: "/produkt/great-dane-extra-sweet",
        destination: "/produkt/great-dane-extra-sweet-spirit-drink",
        permanent: true,
      },
      {
        source: "/produkt/great-dane-white-rum",
        destination: "/produkt/skotlander-great-dane-white-rum",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-1753",
        destination: "/produkt/hampden-estate-1753-pure-single-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-1753-2",
        destination: "/produkt/hampden-estate-1753-pure-single-jamaica-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-2-y-o-2024-hgml-cognac-cask-665-jamaican-sister-jamaican-single-cask-jamaican-rum",
        destination: "/produkt/hampden-2-y-o-2024-hgml-cognac-cask-665-jamaican-sister",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-2-y-o-2024-hlcf-cognac-cask-1759-jamaican-giant-swallowtail-single-cask-jamaican-rum",
        destination: "/produkt/hampden-2-y-o-2024-hlcf-cognac-cask-1759-jamaican-giant-swallowtail",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-2010lrok",
        destination: "/produkt/hampden-estate-2010-lrok",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-hlcf-classic-2",
        destination: "/produkt/hampden-estate-hlcf-classic",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-hlcf-classic-pure-single-jamaican-rum",
        destination: "/produkt/hampden-estate-hlcf-classic",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-lrok-2010-pure-single-jamaican-rum",
        destination: "/produkt/hampden-estate-2010-lrok",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-batch-3-pure-single-jamaican-rum",
        destination: "/produkt/hampden-estate-pagos-jamaica-pure-single-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-batch-4-high-esters-jamaican-pure-single-rum",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      {
        source: "/produkt/hampden-great-house-distillery-edition-2025-2",
        destination: "/produkt/hampden-great-house-distillery-edition-2025",
        permanent: true,
      },
      {
        source: "/produkt/limited-batch-series-ghana-2020-rum-romdeluxe",
        destination: "/produkt/romdeluxe-limited-batch-series-ghana-rom",
        permanent: true,
      },
      {
        source: "/produkt/limited-batch-series-nicaragua-21-ars-rum-romdeluxe",
        destination: "/produkt/romdeluxe-limited-batch-series-nicaragua-21-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/macnairs-exploration-rom-unpeated",
        destination: "/produkt/macnairs-unpeated-exploration-rum-jamaica",
        permanent: true,
      },
      {
        source: "/produkt/malteco-25-ars-rum-reserva-rara",
        destination: "/produkt/malteco-rum-25-ar-reserva-panama-1",
        permanent: true,
      },
      {
        source: "/produkt/malteco-rum-25-ar-reserva-panama",
        destination: "/produkt/ron-malteco-25-ar",
        permanent: true,
      },
      {
        source: "/produkt/mez-clado-jule-edition-2",
        destination: "/produkt/mez-clado-jule-edition",
        permanent: true,
      },
      {
        source: "/produkt/mez-clado-prestige",
        destination: "/produkt/mezclado-prestige",
        permanent: true,
      },
      {
        source: "/produkt/mezclado-jule-edition",
        destination: "/produkt/mez-clado-jule-edition",
        permanent: true,
      },
      {
        source: "/produkt/mezclado-jule-edition-limited",
        destination: "/produkt/mez-clado-limited-jule-edition",
        permanent: true,
      },
      {
        source: "/produkt/millonario-15-reserva-especial",
        destination: "/produkt/ron-millonario-numero-15-reserva-especial-peru-spirit-drink",
        permanent: true,
      },
      {
        source: "/produkt/mister-fogg-navy-rum",
        destination: "/produkt/planteray-mister-fogg-navy-rum-fl-70-2",
        permanent: true,
      },
      {
        source: "/produkt/nacional-rums-of-jamaica-cambridge-stce-2010",
        destination: "/produkt/national-rums-of-jamaica-cambridge-stce",
        permanent: true,
      },
      {
        source: "/produkt/nacional-rums-of-jamaica-cambridge-stce-2010-12-ars-jamaica-rum",
        destination: "/produkt/national-rums-of-jamaica-cambridge-stce",
        permanent: true,
      },
      {
        source: "/produkt/navy-island-rum-xo-reserve",
        destination: "/produkt/navy-island-jamaica-rum-xo-reserve",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-royal-danish-navy-naval-cadet",
        destination: "/produkt/a-h-riise-royal-danish-navy-naval-cadet",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-xo-reserve-175-anniversary-a-h-riise",
        destination: "/produkt/old-st-croix-xo-reserve-175-years-anniversary",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-15-anos-malt-whisky-finish",
        destination: "/produkt/opthimus-15-ar-barricas-de-malt-whisky-finish-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-15-ar-solera-malt-whisky-finish-den-dominikanske-republik",
        destination: "/produkt/opthimus-15-ar-barricas-de-malt-whisky-finish-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-15-ar-solera-oporto-finish-den-dominikanske-republik",
        destination: "/produkt/opthimus-15-ar-oporto-rum-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-25-anos-malt-whisky-finish",
        destination: "/produkt/opthimus-25-ar-solera-rom-malt-whisky-finish",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-barricas-de-oporto-finish-25-ar",
        destination: "/produkt/opthimus-25-ar-solera-oporto-finish-den-dominikanske-republik",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-barricas-de-oporto-finish-25-ar-2",
        destination: "/produkt/opthimus-25-ar-solera-oporto-finish-den-dominikanske-republik",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-malt-whisky-finish-15-ar",
        destination: "/produkt/opthimus-15-ar-barricas-de-malt-whisky-finish-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-malt-whisky-finish-15-ar-2",
        destination: "/produkt/opthimus-15-ar-barricas-de-malt-whisky-finish-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-malt-whisky-finish-25-ar",
        destination: "/produkt/opthimus-25-ar-solera-rom-malt-whisky-finish",
        permanent: true,
      },
      {
        source: "/produkt/pampero-aniversario-reserva-exclusiva",
        destination: "/produkt/pampero-aniversario-extra-anejo-reserva-exclusiva-rom",
        permanent: true,
      },
      {
        source: "/produkt/papalin-4-years-old-haiti",
        destination: "/produkt/papalin-4-years-haiti-rum",
        permanent: true,
      },
      {
        source: "/produkt/patridom-reserva-especial-fl-70-2",
        destination: "/produkt/1423-aps-patridom-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/patridom-reserve-especial",
        destination: "/produkt/1423-aps-patridom-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/ping-x-plantation-26-ar-trinidad",
        destination: "/produkt/plantation-ping-x-trinidad-26-years",
        permanent: true,
      },
      {
        source: "/produkt/plantation-black-cask-2025",
        destination: "/produkt/planteray-black-cask-2025-edition",
        permanent: true,
      },
      {
        source: "/produkt/plantation-extreme-no-5-2007-barbados-rum",
        destination: "/produkt/plantation-barbados-extreme-no-5-wird-vintage-2007",
        permanent: true,
      },
      {
        source: "/produkt/plantation-gran-anejo-2",
        destination: "/produkt/plantation-gran-anejo",
        permanent: true,
      },
      {
        source: "/produkt/plantation-guyana-vintage-2007-limited-edition",
        destination: "/produkt/plantation-guyana-2007-one-time-limited-edition",
        permanent: true,
      },
      {
        source: "/produkt/plantation-sealander",
        destination: "/produkt/sealander-plantation-rom",
        permanent: true,
      },
      {
        source: "/produkt/plantation-sealander-rom",
        destination: "/produkt/sealander-plantation-rom",
        permanent: true,
      },
      {
        source: "/produkt/plantation-venezuela-vintage-2010-limited-edition",
        destination: "/produkt/plantation-venezuela-2010-one-time-limited-edition",
        permanent: true,
      },
      {
        source: "/produkt/planteray-3-star-white-rum-fl-70-2",
        destination: "/produkt/planteray-3-stars-white-rum",
        permanent: true,
      },
      {
        source: "/produkt/planteray-3-stars-white-rum-2",
        destination: "/produkt/planteray-3-stars-white-rum",
        permanent: true,
      },
      {
        source: "/produkt/planteray-cut-dry-artisanal-coconut-rom",
        destination: "/produkt/planteray-cut-dry-artisanal-coconut-rum-fl-70-2",
        permanent: true,
      },
      {
        source: "/produkt/planteray-grenada-2011-ping-17-grenada-distillery",
        destination: "/produkt/planteray-grenada-distillers-ping-17",
        permanent: true,
      },
      {
        source: "/produkt/planteray-grenada-distillers-ping-17-2",
        destination: "/produkt/planteray-grenada-distillers-ping-17",
        permanent: true,
      },
      {
        source: "/produkt/planteray-jamaica-long-pond-distillery-itp-ping-16-2",
        destination: "/produkt/planteray-jamaica-long-pond-distillery-itp-ping-16",
        permanent: true,
      },
      {
        source: "/produkt/planteray-original-dark",
        destination: "/produkt/planteray-original-dark-rum",
        permanent: true,
      },
      {
        source: "/produkt/planteray-original-dark-fl-70-2",
        destination: "/produkt/planteray-original-dark-rum",
        permanent: true,
      },
      {
        source: "/produkt/planteray-overproof-oftd-artisanal-rom",
        destination: "/produkt/planteray-overproof-oftd-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-prestige-cellar-jamica-stce-1995-31ar",
        destination: "/produkt/planteray-rum-jamaica-stce-1995-prestige-cellar-rom",
        permanent: true,
      },
      {
        source: "/produkt/planteray-rum-mister-fogg-navy-rum",
        destination: "/produkt/planteray-mister-fogg-navy-rum-fl-70-2",
        permanent: true,
      },
      {
        source: "/produkt/planteray-trinidad-vintage-2003-2",
        destination: "/produkt/planteray-trinidad-vintage-2003",
        permanent: true,
      },
      {
        source: "/produkt/puntacana-club-ron-muy-viejo",
        destination: "/produkt/punta-cana-club-ron-muy-viejo",
        permanent: true,
      },
      {
        source: "/produkt/pusser-s-select-aged-151-navy-strength-rum",
        destination: "/produkt/pusser-s-rum-select-age-151",
        permanent: true,
      },
      {
        source: "/produkt/rammstein-limited-edition-cognac-cask-finish-blended-rom",
        destination: "/produkt/rammstein-rum-cognac-cask-finish-limited-edition",
        permanent: true,
      },
      {
        source: "/produkt/renaissance-rum-white-alligator-single-cask-rum",
        destination: "/produkt/renaissance-2018-white-alligator-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/rhum-jm-xo-tres-vieux-agricole-rhum-martinique",
        destination: "/produkt/rhum-jm-tres-vieux-rhum-agricole-xo",
        permanent: true,
      },
      {
        source: "/produkt/river-antoine-rivers-royale-grenadian-rum-blanc",
        destination: "/produkt/rivers-antoine-royal-grenadian-rum",
        permanent: true,
      },
      {
        source: "/produkt/rivers-royale-grenadian-rum",
        destination: "/produkt/rivers-antoine-royal-grenadian-rum",
        permanent: true,
      },
      {
        source: "/produkt/romdeluxe-collectors-series-rum-8-dominican-republic-single-cask-rom",
        destination: "/produkt/romdeluxe-collectors-series-rum-no-8-dominican-republic",
        permanent: true,
      },
      {
        source: "/produkt/ron-1914-edicion-gatun-panama",
        destination: "/produkt/ron-1914-edicion-gatun",
        permanent: true,
      },
      {
        source: "/produkt/ron-abuelo-anejo-xv-tawny-port-cask-finish",
        destination: "/produkt/abuelo-xv-15-ar-tawny-port-cask-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-barcelo-imperial",
        destination: "/produkt/barcelo-imperial-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-cartavio-12-ar-solera-peru-rom",
        destination: "/produkt/ron-cartavio-12-anos-solera",
        permanent: true,
      },
      {
        source: "/produkt/ron-cartavio-solera-12-ar",
        destination: "/produkt/ron-cartavio-12-anos-solera",
        permanent: true,
      },
      {
        source: "/produkt/ron-cartavio-xo-18-ars",
        destination: "/produkt/ron-cartavio-xo-18-anos",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-sherry-cask-finish-2025",
        destination: "/produkt/1423-cristobal-santa-maria-sherry-cask-finish-2025",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-1501-panama-rum-san-blas-exclusiva-12-solera-rom",
        destination: "/produkt/ron-cueva-san-blas-exclusiva-12-panama-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-1501-sistema-12-panama-2",
        destination: "/produkt/ron-cueva-1501-panama-rum-sistema-12-solera",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-1501-sistema-30-panama",
        destination: "/produkt/ron-cueva-1501-sistema-solera-30-panama-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-1501-sistema-8-panama",
        destination: "/produkt/ron-cueva-1501-panama-rum-sistema-8-solera",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-las-perlas-elegante-panama-rum",
        destination: "/produkt/ron-cueva-las-perlas-elegante-18-panama-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-san-blas-exclusiva-12-panama-rum-2",
        destination: "/produkt/ron-cueva-san-blas-exclusiva-12-panama-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-sueno-del-chagres-25-panama-rom",
        destination: "/produkt/ron-cueva-1501-panama-rum-sueno-del-chagres-25-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-cueva-sueno-del-chagres-25-panama-rum",
        destination: "/produkt/ron-cueva-1501-panama-rum-sueno-del-chagres-25-solera-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-esclavo-xo",
        destination: "/produkt/ron-esclavo-xo-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-esclavo-xo-2",
        destination: "/produkt/ron-esclavo-patridom-xo-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-esclavo-xo-cask",
        destination: "/produkt/ron-esclavo-patridom-xo-cask",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-10th-aniversario-cincuenta",
        destination: "/produkt/ron-millonario-10-aniversario-cincuenta-peru-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-aniversario-cincuenta-10-ars-rom",
        destination: "/produkt/ron-millonario-10-aniversario-cincuenta-peru-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-numero-15-reserva-especial-1",
        destination: "/produkt/ron-millonario-numero-15-reserva-especial-peru-spirit-drink",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-numero-15-reserva-rum",
        destination: "/produkt/ron-millonario-numero-15-reserva-especial-peru-spirit-drink",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-xo-reserva-especial-rum",
        destination: "/produkt/ron-millonario-xo-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/ron-millonario-xo-reserva-espicial",
        destination: "/produkt/ron-millonario-xo-reserva-especial",
        permanent: true,
      },
      {
        source: "/produkt/ron-patridom-seleccion-exclusiva-12-solera",
        destination: "/produkt/patridom-seleccion-exclusiva-solera-12-ar",
        permanent: true,
      },
      {
        source: "/produkt/ron-patridom-xo-limited-edition-marsala-wine-cask-finish",
        destination: "/produkt/patridom-xo-limited-edition-marsala-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-patridom-xo-limited-edition-tawny-port-cask-finish",
        destination: "/produkt/patridom-xo-limited-edition-tawny-port-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-quorhum-12-anos-solera-den-dominikanske-republik",
        destination: "/produkt/ron-quorhum-12-ar-solera-rom-fra-den-dominikanske-republik",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-15-yo-la-isabella-2008",
        destination: "/produkt/ron-sostenible-15-ar-la-isabela-2008-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-15yo-la-isabela-2008",
        destination: "/produkt/ron-sostenible-15-ar-la-isabela-2008-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-8-ars-rom",
        destination: "/produkt/ron-sostenible-8-ar-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-la-isabela-2008-15-ars-rom",
        destination: "/produkt/ron-sostenible-15-ar-la-isabela-2008-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-trible-cask-8-yo",
        destination: "/produkt/ron-sostenible-8-ar-triple-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-zacapa-la-pasion-heavenly-cask-collection",
        destination: "/produkt/ron-zacapa-heavenly-cask-la-pasion-2023",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-18-years-old-panama-rum",
        destination: "/produkt/rum-nation-panama-18-ar-decanter",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-2002-barbados-8-ar",
        destination: "/produkt/rum-nation-barbados-8-y-o",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-barbados-8-yo",
        destination: "/produkt/rum-nation-barbados-8-y-o",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-british-guyana-7-ar-cask-strength",
        destination: "/produkt/rum-nation-british-guyana-2020-release-7-ar-cask-strength-rom",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-british-guyana-7-yo-cask-strenght",
        destination: "/produkt/rum-nation-british-guyana-2020-release-7-ar-cask-strength-rom",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-demerara-no-14-solera",
        destination: "/produkt/rum-nation-solera-no-14-demerara-guyana",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-demerara-nr-14",
        destination: "/produkt/rum-nation-solera-no-14-demerara-guyana",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-guadeloupe-blanc-rom-agricole",
        destination: "/produkt/rum-nation-guadeloupe-blanc-rhum-agricole",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-jamaica-5-ar-cask-strength-sherry-cask-oloroso",
        destination: "/produkt/rum-nation-jamaica-5-ar-cask-strength",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-jamaica-5-ar-sherry-finish-2",
        destination: "/produkt/rum-nation-jamaica-5-ar-oloroso-sherry-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-jamaica-5-ars",
        destination: "/produkt/rum-nation-jamaica-5-ar",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-panama-10-ar",
        destination: "/produkt/rum-nation-panama-10-ar-3",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-panama-10-ars",
        destination: "/produkt/rum-nation-panama-10-ar-3",
        permanent: true,
      },
      {
        source: "/produkt/rum-nation-panama-18-years-decanter",
        destination: "/produkt/rum-nation-panama-18-ar-decanter",
        permanent: true,
      },
      {
        source: "/produkt/s-b-s-origin-dominican-republic-aroma-grande-white-rum",
        destination: "/produkt/sbs-origin-dominican-republic-aroma-grande-rom",
        permanent: true,
      },
      {
        source: "/produkt/selected-series-5-ars-dominican-republic-no-2-rom-de-luxe",
        destination: "/produkt/romdeluxe-selected-series-rum-no-2-dominican-republic-rom",
        permanent: true,
      },
      {
        source: "/produkt/selected-series-caribbean-blend-no-4-rom-de-luxe",
        destination: "/produkt/romdeluxe-selected-series-rum-no-4-caribbean-blend-rom",
        permanent: true,
      },
      {
        source: "/produkt/smith-cross-traditional-jamaica-rum-hayman-s-rom",
        destination: "/produkt/smith-cross-traditional-jamaica-rum",
        permanent: true,
      },
      {
        source: "/produkt/takamaka-extra-noir-rum",
        destination: "/produkt/takamaka-extra-noir-charred-cask-rum",
        permanent: true,
      },
      {
        source: "/produkt/takamaka-kreol-cask-rum",
        destination: "/produkt/takamaka-kreol-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/velier-foursquare-plenipotenziario-single-blended-rum",
        destination: "/produkt/foursquare-plenipotenziario-12-ar-single-blended-rom",
        permanent: true,
      },
      {
        source: "/produkt/velier-guyana-2004-small-batch-old-guyana-rum",
        destination: "/produkt/guyana-2004-small-batch-velier",
        permanent: true,
      },
      {
        source: "/produkt/volbeat-seal-the-deal-rum-2",
        destination: "/produkt/volbeat-seal-the-deal-rum",
        permanent: true,
      },
      {
        source: "/produkt/wild-series-no-30-trinidad-30-ars-single-cask-rum-romdeluxe",
        destination: "/produkt/romdeluxe-wild-series-rum-30-trinidad-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/wild-series-no-40-australia-15-ars-single-cask-romdeluxe",
        destination: "/produkt/romdeluxe-wild-series-rum-40-australia-2007-single-cask-rom",
        permanent: true,
      },
      {
        source: "/produkt/wild-series-origins-no-5-guadeloupe",
        destination: "/produkt/romdeluxe-wild-series-origin-no-5-guadeloupe-rom",
        permanent: true,
      },
      {
        source: "/produkt/zacapa-23-y-o-la-pasion-heavenly-cask-collection",
        destination: "/produkt/ron-zacapa-heavenly-cask-la-pasion-2023",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-reserve-30-ar-2",
        destination: "/produkt/zafra-master-reserve-30-ar",
        permanent: true,
      },
      {
        source: "/produkt/zafra-master-reserve-30-ars",
        destination: "/produkt/zafra-master-reserve-30-ar",
        permanent: true,
      },
      // Runde 9-tilskud (2026-12-20): Wild Series No. 57-magnum, Rombo-taber -> Whisky.dk-keeper
      {
        source: "/produkt/romdeluxe-wild-series-rum-no-57-jamaica-2024-magnum",
        destination: "/produkt/romdeluxe-wild-series-rum-57-jamaica-berlin-rumfest-2024-magnum-single-cask-rom",
        permanent: true,
      },
      // Fusionsrunde 10 (2026-12-20): Havnens-kandidatrunde, 31 klynger / 44 tabere,
      // 3.580 -> 3.535 produkter (incl. Wild Series No. 57-tilskuddet ovenfor).
      // Journal: scripts/fusion/fusion_round10_redirects.md
      {
        source: "/produkt/espero-caribbean-banana-rum-liquer",
        destination: "/produkt/a-michler-ron-espero-caribbean-banana-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-espero-caribbean-banana-rum",
        destination: "/produkt/a-michler-ron-espero-caribbean-banana-rum",
        permanent: true,
      },
      {
        source: "/produkt/espero-caribbean-coconut-rum-40-procent-gaveaeske-med-to-glas",
        destination: "/produkt/a-michler-ron-espero-coconut-rum-gavesaet-med-2-glas-romlikor",
        permanent: true,
      },
      {
        source: "/produkt/espero-caribbean-coconut",
        destination: "/produkt/a-michler-ron-espero-coconut-rum-romlikor",
        permanent: true,
      },
      {
        source: "/produkt/ron-espero-coconut-rum",
        destination: "/produkt/a-michler-ron-espero-coconut-rum-romlikor",
        permanent: true,
      },
      {
        source: "/produkt/autentico-nativo-overproof-panama",
        destination: "/produkt/autentico-nativo-overproof-rum",
        permanent: true,
      },
      {
        source: "/produkt/autentico-nativo-15-y-o-romflaske-fra-panama-med-15-ars-lagring-autentico-nativo-15-y-o-modnet-panamansk-rom-med-vanilje-og-torret-frugt-autentico-nativo-15-ar-gammel-rom-panama-mork-flaske-med-elegant-label",
        destination: "/produkt/autentico-nativo-rum-15-ars",
        permanent: true,
      },
      {
        source: "/produkt/autentico-nativo-rum-xo",
        destination: "/produkt/autentico-nativo-xo-panama-elegant-mork-romflaske-panama-rom-autentico-nativo-xo-lagret-i-cognacfadsfade-autentico-nativo-xo-premium-panamansk-rom-med-gylden-ravfarve",
        permanent: true,
      },
      {
        source: "/produkt/don-q-151-overproof-rom",
        destination: "/produkt/don-q-151-overproof-puerto-rico-rom",
        permanent: true,
      },
      {
        source: "/produkt/don-q-151-proof",
        destination: "/produkt/don-q-151-overproof-puerto-rico-rom",
        permanent: true,
      },
      {
        source: "/produkt/don-q-double-wood-port-cask-finish",
        destination: "/produkt/don-q-double-cask-port-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/english-harbour-5-y-o-madeira-cask-finish",
        destination: "/produkt/english-harbour-madeira-cask-finish-rom",
        permanent: true,
      },
      {
        source: "/produkt/oliver-s-exquisito-1990",
        destination: "/produkt/exquisito-1990-oliver-ron-de-santo-domingo-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/oliver-s-exquisito-soleras-1990-rom",
        destination: "/produkt/exquisito-1990-oliver-ron-de-santo-domingo-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/alt-tekst-alternativ-tekst-monsters-of-rum-jamaica-mork-og-intens-jamaicansk-romflaske-jamaica-rum-monsters-of-rum-kraftfuld-stil-fra-caribien-monsters-of-rum-jamaica-hojester-rom-med-tropisk-frugtkarakter",
        destination: "/produkt/monsters-of-rum-anansi-jamaicansk-rom",
        permanent: true,
      },
      {
        source: "/produkt/monsters-of-rum-colombia",
        destination: "/produkt/monsters-of-rum-caiman-colombiansk-rom",
        permanent: true,
      },
      {
        source: "/produkt/navy-island-jamaica-navy-str",
        destination: "/produkt/navy-island-navy-strength-jamaica",
        permanent: true,
      },
      {
        source: "/produkt/navy-island-navy-strength-rom",
        destination: "/produkt/navy-island-navy-strength-jamaica",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-elixir-orange-grove-2",
        destination: "/produkt/old-st-croix-elixir-orange-grove",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-elixir-orange-grove-fl-70-2",
        destination: "/produkt/old-st-croix-elixir-orange-grove",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-royal-danish-navy-strength-sukkerrorsbaseret-spiritus",
        destination: "/produkt/old-st-croix-royal-danish-navy-strength",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-master-selection-12",
        destination: "/produkt/opthimus-12-master-selection-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-rum-12-master-selection",
        destination: "/produkt/opthimus-12-master-selection-rom",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-21-magna-cum-laude-rom",
        destination: "/produkt/opthimus-magna-cum-laude-21",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-25-summa-cum-laude-rom",
        destination: "/produkt/opthimus-summa-cum-laude-25",
        permanent: true,
      },
      {
        source: "/produkt/oliver-oliver-puntacana-tesoro-xo",
        destination: "/produkt/puntacana-tesoro",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-encanto-13-artisanal-rum-2",
        destination: "/produkt/quorhum-encanto-13-yo-artisanal-rum-flaske-med-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-quorhum-encanto",
        destination: "/produkt/quorhum-encanto-13-yo-artisanal-rum-flaske-med-rom",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-port-cask-limited-edition-rum",
        destination: "/produkt/quorhum-port-cask-limited-edition-rom",
        permanent: true,
      },
      {
        source: "/produkt/quorhum-terra-nova-16-artisanal-rum-2",
        destination: "/produkt/quorhum-terra-nova-16-years-artisanal-rum-flaske-med-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-8-ar-triple-cask-rom",
        destination: "/produkt/ron-sostenible-8-ar-triple-cask-the-conscious-choice-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-sostenible-triple-cask-8-y-o",
        destination: "/produkt/ron-sostenible-8-ar-triple-cask-the-conscious-choice-dominikanske-republik-rom",
        permanent: true,
      },
      {
        source: "/produkt/venezuela-xo-25th-anniversary-rum-nation",
        destination: "/produkt/rum-nation-venezuela-xo-25th-anniversary",
        permanent: true,
      },
      {
        source: "/produkt/eksklusiv-flaske-af-ron-santiago-de-cuba-20-years-old-extra-anejo-rom-i-elegant-gaveaeske",
        destination: "/produkt/santiago-de-cuba-20-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-santiago-de-cuba-20-ars-extra-anejo-gran-reserva-cuba",
        destination: "/produkt/santiago-de-cuba-20-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/ron-santiago-de-cuba-20-y-o-extra-anejo",
        destination: "/produkt/santiago-de-cuba-20-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/ostrigsk-inlander-rum-med-karamel-krydderier-og-toastet-sukker-perfekt-til-cocktails-og-varme-drikke",
        destination: "/produkt/stroh-80-2",
        permanent: true,
      },
      {
        source: "/produkt/stroh-jagertee-2",
        destination: "/produkt/stroh-jagertee",
        permanent: true,
      },
      {
        source: "/produkt/stroh-80-original-inlander-rum-1-liters-flaske-med-den-ikoniske-buede-form-og-orange-etiket-fra-havnens-vin",
        destination: "/produkt/stroh-original",
        permanent: true,
      },
      {
        source: "/produkt/takamaka-blanc-rum",
        destination: "/produkt/takamaka-blanc-seychellerne-hvid-rom",
        permanent: true,
      },
      {
        source: "/produkt/takamaka-rum-blanc-lys-romflaske-med-eksotisk-etiket-fra-seychellerne-hos-havnens-vin",
        destination: "/produkt/takamaka-blanc-seychellerne-hvid-rom",
        permanent: true,
      },
      {
        source: "/produkt/terra-verde-cask-strength-x-o",
        destination: "/produkt/terra-verde-xo-cask-strength",
        permanent: true,
      },
      {
        source: "/produkt/worthy-park-rom-calvados-finish-limited-edt",
        destination: "/produkt/worthy-park-special-cask-finish-calvados-10-y-o-mork-jamaicansk-romflaske-worthy-park-calvados-finish-10-ar-pot-still-rom-med-aeble-og-traenoter-worthy-park-jamaica-calvados-finish-limited-edition-10-ar-gammel-romflaske",
        permanent: true,
      },
      {
        source: "/produkt/worthy-park-special-cask-series-calvados-rom",
        destination: "/produkt/worthy-park-special-cask-finish-calvados-10-y-o-mork-jamaicansk-romflaske-worthy-park-calvados-finish-10-ar-pot-still-rom-med-aeble-og-traenoter-worthy-park-jamaica-calvados-finish-limited-edition-10-ar-gammel-romflaske",
        permanent: true,
      },
      // ===== FUSIONSRUNDE 11 (2026-12-20): Diplomatico Reserva Exclusiva =====
      // 2 klynger / 6 tabere. Journal: scripts/fusion/fusion_round11_redirects.md
      // NB: /produkt/diplomatico-reserva-exclusiva-2 fandtes allerede som redirect
      // (tidligere runde, samme destination) — ikke duplikeret her.
      {
        source: "/produkt/diplomatico-reserva-exclusiva-gb",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo-1",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-reserva-exclusiva-rum",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo-1",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-reserva-exclusiva",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo",
        permanent: true,
      },
      {
        source: "/produkt/diplomatico-reserva-exclusiva-fl-35",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo",
        permanent: true,
      },
      {
        source: "/produkt/mini-diplomatico-reserva-exclusiva-rum",
        destination: "/produkt/diplomatico-reserva-exclusiva-ron-antiguo",
        permanent: true,
      },
      // ===== FUSIONSRUNDE 11b (2026-12-21): El Dorado 12 års/years =====
      // Journal: scripts/fusion/fusion_round11b_redirects.md
      {
        source: "/produkt/el-dorado-12-ars-2",
        destination: "/produkt/el-dorado-12-years",
        permanent: true,
      },
      {
        source: "/produkt/el-dorado-12-ar-rom",
        destination: "/produkt/el-dorado-12-years",
        permanent: true,
      },
      // ===== FUSIONSRUNDE 11c (2026-12-21): Havana Club Añejo 3 (v3-audit-bonus) =====
      {
        source: "/produkt/anejo-3-yo-rum",
        destination: "/produkt/havana-club-anejo-3-anos",
        permanent: true,
      },
      // ===== SANTIAGO DE CUBA 12 ÅR (2026-12-21): screenshot-dublet, journal: scripts/fusion/santiago_12_fusion_20261221.sql =====
      {
        source: "/produkt/santiago-de-cuba-12-ar",
        destination: "/produkt/ron-santiago-de-cuba-12-ar-extra-anejo-cuba-rom",
        permanent: true,
      },
      // ===== ABUELO-GAVEÆSKE (2026-12-21): 3 tabere → Rombo-keeper, journal: scripts/fusion/abuelo_giftbox_fusion_20261221.sql =====
      {
        source: "/produkt/abuelo-12-ar-anejo-abuelo-two-oaks-giftbox",
        destination: "/produkt/abuelo-12-ar-abuelo-xii-two-oaks-sample",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-12yo-abuelo-two-oaks",
        destination: "/produkt/abuelo-12-ar-abuelo-xii-two-oaks-sample",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-12yo-abuelo-two-oaks-rom",
        destination: "/produkt/abuelo-12-ar-abuelo-xii-two-oaks-sample",
        permanent: true,
      },
      // ===== ABUELO 7 ÅR (2026-12-21): 4 tabere → 6-links-keeper, journal: scripts/fusion/abuelo7_fusion_20261221.sql =====
      {
        source: "/produkt/ron-abuelo-7-ar",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/mac-y-ron-abuelo-7-ars",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-anejo-reserva-superior-7-y-o",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-anejo-reserva-superior-7-yo-rom",
        destination: "/produkt/ron-abuelo-7-ar-rom-fra-panama",
        permanent: true,
      },
      // ===== ABUELO 12 ÅR (2026-12-22): 6 tabere → 3-links-keeper, journal: scripts/fusion/abuelo12_fusion_20261222.sql =====
      {
        source: "/produkt/abuelo-anejo-12-years-rom",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-12-ar-anejo-gran-reserva",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/abuelo-anejo-gran-reserva-12-ars-rom",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-abuelo-12-ar",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/ron-abuelo-anejo-12-anos",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      {
        source: "/produkt/mac-y-ron-abuelo-12-ars",
        destination: "/produkt/ron-abuelo-12-ar-gran-reserva-rum",
        permanent: true,
      },
      // ===== ADMIRAL RODNEY HMS FORMIDABLE (2026-12-22): 1 taber → keeper, journal: scripts/fusion/admiral_rodney_formidable_fusion_20261222.sql =====
      {
        source: "/produkt/admiral-rodney-hms-formidable",
        destination: "/produkt/admiral-rodney-hms-formidable-st-lucia-rom",
        permanent: true,
      },
      // ===== ADMIRAL RODNEY-FLÅDEN (2026-12-22): Monarch/Princessa/Royal Oak, journal: scripts/fusion/admiral_rodney_fleet_fusion_20261222.sql =====
      {
        source: "/produkt/admiral-rodney-hms-monarch-rum",
        destination: "/produkt/admiral-rodney-hms-monarch-st-lucia-rom",
        permanent: true,
      },
      {
        source: "/produkt/admiral-rodney-hms-princessa-st-lucia-rom",
        destination: "/produkt/admiral-rodney-hms-princessa-rum",
        permanent: true,
      },
      {
        source: "/produkt/admiral-rodney-hms-royal-oak-st-lucia-rom",
        destination: "/produkt/admiral-rodney-hms-royal-oak",
        permanent: true,
      },
      // ===== A.H. RIISE / OLD ST. CROIX-FAMILIEN (2026-12-22): 5 klynger, 10 tabere, journal: scripts/fusion/ah_riise_familie_fusion_20261222.sql =====
      {
        source: "/produkt/old-st-croix-non-plus-ultra-very-rare",
        destination: "/produkt/a-h-riise-non-plus-ultra-very-rare",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-non-plus-ultra-very-rare-old-edition",
        destination: "/produkt/a-h-riise-non-plus-ultra-very-rare",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-spirits-a-h-riise-non-plus-ultra-ambre-d-or-excellence",
        destination: "/produkt/old-st-croix-non-plus-ultra-ambre-d-or-excellence",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-non-plus-ultra-ambre-d-or-excellence-fl-70-2",
        destination: "/produkt/old-st-croix-non-plus-ultra-ambre-d-or-excellence",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-spirits-a-h-riise-the-thin-blue-line-denmark",
        destination: "/produkt/old-st-croix-xo-reserve-the-thin-blue-line",
        permanent: true,
      },
      {
        source: "/produkt/a-h-riise-xo-thin-blue-line",
        destination: "/produkt/old-st-croix-xo-reserve-the-thin-blue-line",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-xo-reserve-the-thin-blue-line-fl-70-2",
        destination: "/produkt/old-st-croix-xo-reserve-the-thin-blue-line",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-frogman-conventus-ranae",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-frogman-conventus-ranae",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-royal-danish-navy-frogman-conventus-ranae",
        destination: "/produkt/a-h-riise-spirits-a-h-riise-frogman-conventus-ranae",
        permanent: true,
      },
      {
        source: "/produkt/old-st-croix-royal-danish-navy-the-frigate-jylland-fl-70-2",
        destination: "/produkt/old-st-croix-danish-navy-frigate-jylland",
        permanent: true,
      },
      // ===== CRISTOBAL SANTA MARIA-FAMILIEN (2026-12-22): 6 klynger, 8 tabere, journal: scripts/fusion/cristobal_santa_maria_fusion_20261222.sql =====
      {
        source: "/produkt/cristobal-santa-maria-calvados-finish",
        destination: "/produkt/1423-cristobal-santa-maria-calvados-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-calvados-finish-dominikanske-republik-rom",
        destination: "/produkt/1423-cristobal-santa-maria-calvados-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-red-wine-cask-finish-dominikanske-republik-rom",
        destination: "/produkt/1423-cristobal-santa-maria-red-wine-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-moscatel-finish-dominikanske-republik-rom",
        destination: "/produkt/1423-ron-cristobal-santa-maria-moscatel-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-pineau-cask-finish",
        destination: "/produkt/1423-ron-cristobal-santa-maria-pineau-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-pineau-de-charentes-finish-dominikanske-republik-rom",
        destination: "/produkt/1423-ron-cristobal-santa-maria-pineau-cask-finish",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-2009-vintage-dominikanske-republik-rom",
        destination: "/produkt/1423-ron-cristobal-santa-maria-vintage-2009",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-px-sherry-finish-2025-dominikanske-republik-rom",
        destination: "/produkt/1423-cristobal-santa-maria-sherry-cask-finish-2025",
        permanent: true,
      },
      // ===== EMPEROR-FAMILIEN (2026-12-22): 4 klynger, 6 tabere, journal: scripts/fusion/emperor_familie_fusion_20261222.sql =====
      {
        source: "/produkt/emperor-mauritian-rum-private-collection-chateau-pape-clement-finish",
        destination: "/produkt/emperor-private-collection-chateau-pape-clement-finish",
        permanent: true,
      },
      {
        source: "/produkt/emperor-private-collection-mauritius-rom-chateau-pape-clement-finish",
        destination: "/produkt/emperor-private-collection-chateau-pape-clement-finish",
        permanent: true,
      },
      {
        source: "/produkt/emperor-rum-private-collection-chateau-pape-clement-finish",
        destination: "/produkt/emperor-private-collection-chateau-pape-clement-finish",
        permanent: true,
      },
      {
        source: "/produkt/emperor-mauritian-rum-heritage",
        destination: "/produkt/emperor-heritage-premium-mauritian-blended-rom",
        permanent: true,
      },
      {
        source: "/produkt/emperor-mauritian-rum-aged-blend-sherry-finish",
        destination: "/produkt/emperor-rom-sherry-finish-premium-mauritian-blended-rum",
        permanent: true,
      },
      {
        source: "/produkt/emperor-mauritian-rum-royal-spiced",
        destination: "/produkt/emperor-rom-royal-spiced-premium-mauritian-blended-rum",
        permanent: true,
      },
      // ===== SMÅBATCH (2026-12-22): Volbeat, Pusser's x2, Duppy Share, Santos Dumont, Trois Rivières, journal: scripts/fusion/smabatch_fusion_20261222.sql =====
      {
        source: "/produkt/volbeat-seal-the-deal-premium-solera-caribbean-rom",
        destination: "/produkt/volbeat-seal-the-deal-rum",
        permanent: true,
      },
      {
        source: "/produkt/pusser-s-blue-label-rom",
        destination: "/produkt/pusser-s-blue-label-british-navy-rum",
        permanent: true,
      },
      {
        source: "/produkt/pussers-rum-night-watch-black-strap-mork-rom",
        destination: "/produkt/pusser-s-night-watch-black-strap-rum-1",
        permanent: true,
      },
      {
        source: "/produkt/duppy-share-legacy-xo-spiced-rom",
        destination: "/produkt/the-duppy-share-legacy-edition-xo-spiced-rom",
        permanent: true,
      },
      {
        source: "/produkt/santos-dumont-heritage-brasilien-rom",
        destination: "/produkt/santos-dumont-heritage",
        permanent: true,
      },
      {
        source: "/produkt/trois-rivieres-cuvee-de-locean-rhum-agricole-blanc-martinique-rom",
        destination: "/produkt/trois-rivieres-cuvee-de-locean-2",
        permanent: true,
      },
      // ===== BUCKET A-BATCH (2026-12-23): Appleton 21, Barceló Onyx, Eminente x2, Hampden Pagos B4, journal: scripts/fusion/bucket_a_fusion_20261223.sql =====
      {
        source: "/produkt/appleton-estate-21-ar-limited-edition",
        destination: "/produkt/appleton-estate-21-year-old",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-21-ar-nassau-valley-casks-rom",
        destination: "/produkt/appleton-estate-21-year-old",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-21-ar-single-estate-nassau-valley-cask-jamaica-rom",
        destination: "/produkt/appleton-estate-21-year-old",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-21-ar-single-estate-rum-jamaica",
        destination: "/produkt/appleton-estate-21-year-old",
        permanent: true,
      },
      {
        source: "/produkt/appleton-estate-21-yo-jamaica-rum-fl-70-2",
        destination: "/produkt/appleton-estate-21-year-old",
        permanent: true,
      },
      {
        source: "/produkt/ron-barcelo-imperial-onyx-dominikanske-republik-rom",
        destination: "/produkt/barcelo-imperial-onyx",
        permanent: true,
      },
      {
        source: "/produkt/eminente-ambar-claro",
        destination: "/produkt/eminente-ambar-claro-3-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/eminente-ambar-claro-rom",
        destination: "/produkt/eminente-ambar-claro-3-ars-rom",
        permanent: true,
      },
      {
        source: "/produkt/eminente-reserva-7-ars-rom",
        destination: "/produkt/eminente-rom-7-ar-cuba-rom",
        permanent: true,
      },
      {
        source: "/produkt/eminente-reserva-rom",
        destination: "/produkt/eminente-rom-7-ar-cuba-rom",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-4-high-esters",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-batch-4-high-esters",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      // ===== PAGOS-SLUTSTRYG + PX SHERRY (2026-12-23), journal: scripts/fusion/pagos_og_px_fusion_20261223.sql =====
      {
        source: "/produkt/hampden-estate-pagos-jamaica-pure-single-rom",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      {
        source: "/produkt/hampden-estate-pagos-2023-jamaica-rum",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      {
        source: "/produkt/hampden-pagos-batch-3-2024",
        destination: "/produkt/hampden-pagos-batch-4-jamaican-rum-high-esters",
        permanent: true,
      },
      {
        source: "/produkt/ron-cristobal-santa-maria-2009-px-sherry-cask",
        destination: "/produkt/ron-cristobal-santa-maria-px-sherry-finish-dominikanske-republik-rom",
        permanent: true,
      },
      // ===== BUCKET B SIKRE (2026-12-23): Renegade x2, Opthimus Oporto, HOHW XO/Spiced, Bombarda, journal: scripts/fusion/bucket_b_fusion_20261223.sql =====
      {
        source: "/produkt/renegade-cane-rum-pre-cask-dunfermline-column-still",
        destination: "/produkt/renegade-dunfermline-column-still",
        permanent: true,
      },
      {
        source: "/produkt/renegade-single-farm-origin-pre-cask-column-still-dunfermline-c1-rom",
        destination: "/produkt/renegade-dunfermline-column-still",
        permanent: true,
      },
      {
        source: "/produkt/renegade-cane-rum-pre-cask-dunfermline-pot-still",
        destination: "/produkt/renegade-dunfermline-pot-still",
        permanent: true,
      },
      {
        source: "/produkt/renegade-single-farm-origin-pre-cask-pot-still-dunfermline-p1-rom",
        destination: "/produkt/renegade-dunfermline-pot-still",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-25-anos-solera-metodo-solera-oporto-ron-artesanal",
        destination: "/produkt/opthimus-25-ar-solera-oporto-finish-den-dominikanske-republik",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-25-ar-solera-rom-oporto-finish",
        destination: "/produkt/opthimus-25-ar-solera-oporto-finish-den-dominikanske-republik",
        permanent: true,
      },
      {
        source: "/produkt/come-hell-or-high-water-xo-rom",
        destination: "/produkt/come-hell-or-high-water-xo-giftpack",
        permanent: true,
      },
      {
        source: "/produkt/hell-or-high-water-xo",
        destination: "/produkt/come-hell-or-high-water-xo-giftpack",
        permanent: true,
      },
      {
        source: "/produkt/hell-or-high-water-xo-small-batch-rom",
        destination: "/produkt/come-hell-or-high-water-xo-giftpack",
        permanent: true,
      },
      {
        source: "/produkt/come-hell-or-high-water-spiced-rum",
        destination: "/produkt/hell-or-high-water-spiced-spirit-drink-small-batch-rom",
        permanent: true,
      },
      // HOHW XO-slutstry (2026-12-23): Holte = samme XO, journal: scripts/fusion/hohw_xo_holte_fusion_20261223.sql
      {
        source: "/produkt/hell-or-high-water-rom",
        destination: "/produkt/come-hell-or-high-water-xo-giftpack",
        permanent: true,
      },
      // OPTHIMUS 21 (2026-12-23): to ægte produkter (Jonas-etiket), journal: scripts/fusion/opthimus_21_fusion_20261223.sql
      {
        source: "/produkt/opthimus-21-ar-den-dominikanske-republik",
        destination: "/produkt/opthimus-21-anos-magna-cum-laude",
        permanent: true,
      },
      {
        source: "/produkt/opthimus-dominicano-21-ar",
        destination: "/produkt/opthimus-21-anos-magna-cum-laude",
        permanent: true,
      },
      // OPTHIMUS 25 (2026-12-23): Spitus 38% = regular (Jonas-etiket), journal: scripts/fusion/opthimus_25_fusion_20261223.sql
      {
        source: "/produkt/opthimus-25-anos-summa-cum-laude",
        destination: "/produkt/opthimus-25-years-solera-ron-artesanal",
        permanent: true,
      },
      {
        source: "/produkt/bombarda-falconet-dark-8-ar-med-lyst-stativ-sort-flaske-blended-dark-caribbean-rom",
        destination: "/produkt/bombarda-falconet-dark-8-ar-sort-flaske-blended-dark-caribbean-rom",
        permanent: true,
      },
      {
        source: "/produkt/bombarda-falconet-dark-8-ar-med-sort-stativ-sort-flaske-blended-dark-caribbean-rom",
        destination: "/produkt/bombarda-falconet-dark-8-ar-sort-flaske-blended-dark-caribbean-rom",
        permanent: true,
      },
    ];
  },
};

export default nextConfig;
