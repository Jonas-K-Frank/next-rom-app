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
    ];
  },
};

export default nextConfig;
