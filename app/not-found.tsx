import Image from "next/image";
import Link from "next/link";

/**
 * Custom 404-side: rammer en død URL (fx en gammel UUID-adresse eller
 * en slåfejl i en slug) i samme blyantstreg-stil som resten af kataloget.
 * Peger besøgende videre mod forsiden i stedet for at lade dem gå tom-
 * hændet fra sitet.
 */
export default function NotFound() {
  return (
    <main className="flex w-full flex-1 flex-col bg-[#FAF6F3]">
      <div className="mx-auto flex w-full max-w-5xl flex-1 flex-col items-center gap-6 px-4 py-16 text-center">
      <p className="text-[13px] font-bold uppercase tracking-[4px] text-pencil-accent">
        404 · Tømt glas
      </p>

      {/* Illustration uden ramme, let roteret — fylder maksimalt */}
      <div className="relative w-full max-w-[560px] -rotate-[0.6deg]">
        <div className="relative aspect-square">
          <Image
            src="/404.png"
            alt="Illustration af en flaske rom der ikke kunne findes"
            fill
            priority
            quality={70}
            className="object-contain"
            sizes="(min-width: 600px) 560px, 100vw"
          />
        </div>
      </div>

      <h1 className="text-3xl font-bold tracking-tight sm:text-4xl">
        Denne flaske kan ikke findes
      </h1>

      <p className="max-w-[46ch] text-[15px] leading-relaxed text-foreground/90">
        Men kataloget har stadig over 2.800 flasker stående, så der er masser
        at vælge mellem.
      </p>

      <Link
        href="/"
        className="-rotate-1 rounded-[2px] bg-foreground px-6 py-3 text-sm font-medium text-background shadow-[2px_3px_0_rgba(17,17,17,0.15)] hover:bg-pencil-accent"
      >
        Tilbage til kataloget
      </Link>
      </div>
    </main>
  );
}
