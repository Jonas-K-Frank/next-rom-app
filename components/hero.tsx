import type { CatalogStats } from "@/lib/data/products";
import Link from "next/link";
import Image from "next/image";

export function Hero({ stats }: { stats: CatalogStats }) {
  return (
    <section className="pt-12 pb-4">
      <div className="mx-auto max-w-5xl px-4">
        <div className="grid gap-8 sm:grid-cols-2">
          <div>
            {/* amber-700 (IKKE 600): Lighthouse 2026-12-14 — amber-600
                (#e17100) gav kun 3,07:1 mod baggrunden; amber-700
                (#b45309) = 4,83:1 og holder WCAG 4.5:1-kravet. */}
            <span className="block text-sm font-semibold tracking-wide uppercase text-amber-700">
              Vi har gjort det let for dig at finde din næste rom
            </span>
            {/* NB: Texten må ikke overstige ~64px: "Romkataloget" er ét ord,
                der ikke kan linjeskiftes, så en større font flyder
                ud over kolonnen og forsvinder bag illustrationen til højre.
                Fredericka findes kun i weight 400; font-bold (Jonas' valg
                2026-11-28) er syntetisk tykkelse — den fylder den tynde
                skitse-skrift ud, så logoet ikke "forsvinder". Skift ikke
                tilbage uden at tjekke med Jonas. */}
            {/* block er VIGTIGT: uden den er <a> inline, og margin-top
                ignoreres (deraf den tidligere "forskudte" luft). */}
            <Link href="/" className="brand block mt-6 mb-4 text-5xl font-bold tracking-tight leading-none sm:text-[64px]" style={{ fontFamily: "var(--font-fredericka)" }}>Romkataloget</Link>
            <h1 className="mt-12 text-3xl font-bold leading-tight tracking-tight sm:text-4xl lg:text-4xl">
             Din genvej til den perfekte flaske rom
            </h1>
            <p className="mt-4 text-base sm:text-lg text-muted-foreground">
              Her får du det fulde overblik over det danske rom-marked. Vi samler sortimentet fra flere danske forhandlere, så du nemt kan sammenligne alt fra hverdagsrom til sjældne flasker. Slut med at lede i flere forskellige webshops. Find din næste favorit her.
            </p>
            <div className="mt-12 flex flex-col gap-6 sm:gap-8">
              <div className="flex items-start gap-4">
                <img src="/alle-store-forhandlere.svg" alt="" className="h-16 w-16 shrink-0 -mt-3" />
                <div>
                  <h3 className="font-semibold text-header">Alle store forhandlere</h3>
                  <p className="text-sm text-muted-foreground">
                    Kataloget spænder fra specialbutikker til landets største supermarkeder.
                  </p>
                </div>
              </div>
              <div className="flex items-start gap-4">
                <img src="/kun-danske-butikker.svg" alt="" className="h-16 w-16 shrink-0 -mt-4" />
                <div>
                  <h3 className="font-semibold text-header">Kun danske butikker</h3>
                  <p className="text-sm text-muted-foreground">
                    Gå på opdagelse i flere danske webshops samlet ét sted.
                  </p>
                </div>
              </div>
            </div>
          </div>
          <div className="relative aspect-[4/3] sm:aspect-[3/4]">
            {/* Hero-billede: over folden, derfor priority (LCP-element).
                next/image giver AVIF/WebP-konvertering og responsiv bredde
                på tværs af skærmstile — JPEG-kilden i public/ er 237 KB uoptimeret. */}
            <Image
              src="/Rom-illustration.jpg"
              alt="Rom illustration: en flaske rom på rustik baggrund"
              fill
              priority
              quality={70}
              sizes="(min-width: 640px) 50vw, 100vw"
              className="rounded-lg object-cover"
            />
          </div>
        </div>
      </div>
    </section>
  );
}
