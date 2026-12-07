import type { Metadata } from "next";
import Link from "next/link";
import { getCatalogStats } from "@/lib/data/products";
import { PencilFrame } from "@/components/pencil-frame";
import { BackButton } from "@/components/back-button";

// Statiske tekster + produkt-/forhandlertal → cach i 1 time som resten
// af sitet (ISR), så tallene følger med den månedlige opdatering.
// NB: Antal webshops/produkter hentes LEVENDE fra catalog_stats —
// hard-code aldrig tal her, de ændrer sig ved hver butiksrunde.
export const revalidate = 3600;

export const metadata: Metadata = {
  title: "Om Romkataloget | Bag om Danmarks store rom-katalog",
  description:
    "Romkataloget samler rom fra danske forhandlere ét sted. Læs hvordan priserne indsamles, og hvem der står bag kataloget.",
  alternates: { canonical: "/om" },
};

export default async function AboutPage() {
  const stats = await getCatalogStats();

  return (
    <main className="mx-auto w-full max-w-5xl flex-1 px-4 py-12">
      <BackButton />

      <section className="mt-6">
        <span className="inline-block -rotate-3 rounded-[3px] border-[2.5px] border-pencil-accent px-4 py-1 text-[13px] font-bold tracking-[4px] text-pencil-accent uppercase">
          Om Romkataloget
        </span>
        <h1 className="mt-6 text-3xl font-bold leading-tight tracking-tight sm:text-4xl">
          Bygget af en der elsker rom, men blev træt af at lede
        </h1>
        <div className="mt-4 space-y-4 text-base text-muted-foreground sm:text-lg">
          <p>
            Romkataloget startede med en simpel frustration. Jeg elsker rom,
            men jeg blev træt af at hoppe mellem flere forskellige
            danske webshops for at finde ud af, hvem der egentlig havde den
            flaske, jeg ledte efter. Jeg savnede ét samlet sted, hvor man
            kunne få overblik over det danske marked – og det var her, idéen
            til Romkataloget opstod.
          </p>
          <p>
            Målet har været at skabe det værktøj, jeg selv savnede: En
            platform, hvor du kan gå på opdagelse i alt fra
            hverdagsfavoritter til sjældne limited editions, og hvor
            prishistorikken hjælper dig med at gribe det rette tidspunkt
            til at købe.
          </p>
        </div>
      </section>

      <section className="mt-12 grid gap-6 sm:grid-cols-2">
        {/* Sådan holder vi styr på flaskerne */}
        <article className="relative rotate-[0.3deg] rounded-lg bg-[#FBFBF2] p-6 sm:p-8">
          <PencilFrame />
          <div className="relative z-10">
            <h2 className="text-xl font-semibold">
              Sådan holder vi styr på flaskerne
            </h2>
            <div className="mt-4 space-y-3 text-sm text-muted-foreground">
              <p>
                For at gøre søgningen så nem som muligt, indsamler vi
                automatisk sortiment og priser fra {stats.retailerCount}{" "}
                danske webshops – lige fra specialbutikker til
                supermarkeder. Lige nu overvåger vi over{" "}
                {stats.productCount.toLocaleString("da-DK")} forskellige rom.
              </p>
              <p>
                Priserne opdateres løbende, og hver flaske gemmer sin egen
                historik. Da mange flasker kun findes hos én enkelt
                forhandler, fungerer kataloget først og fremmest som et sted
                at opdage nye favoritter. Men når en flaske findes flere
                steder, får du naturligvis alle priserne samlet ét sted.
              </p>
              <p>
                Hvis en flaske er udsolgt alle steder, forsvinder den fra
                kataloget, indtil den er på hylden igen.
              </p>
            </div>
          </div>
        </article>

        {/* Gennemsigtighed og principper */}
        <article className="relative -rotate-[0.4deg] rounded-lg bg-[#FBFBF2] p-6 sm:p-8">
          <PencilFrame />
          <div className="relative z-10">
            <h2 className="text-xl font-semibold">
              Gennemsigtighed og principper
            </h2>
            <p className="mt-2 text-sm text-muted-foreground">
              For at holde kataloget troværdigt, følger jeg et par faste
              principper:
            </p>
            <ul className="mt-4 space-y-3 text-sm text-muted-foreground">
              <li>
                <strong className="text-foreground">Uafhængighed:</strong>{" "}
                Ingen butikker kan købe sig til bedre placeringer i
                kataloget.
              </li>
              <li>
                <strong className="text-foreground">
                  Vejledende priser:
                </strong>{" "}
                Priserne hentes direkte fra forhandlernes egne webshops,
                men det er altid butikkens aktuelle pris og lagerstatus,
                der gælder ved køb.
              </li>
              <li>
                <strong className="text-foreground">Salg:</strong> Vi
                sælger ikke selv spiritus. Klikker du videre til en
                forhandler, foregår handlen direkte hos dem.
              </li>
            </ul>
          </div>
        </article>
      </section>

      {/* Kontakt-placeholder: formularen er ikke koblet på endnu.
          Felterne er deaktiverede, så ingen tror de har sendt noget. */}
      <section className="mt-12">
        <article className="relative rotate-[-0.3deg] rounded-lg bg-[#FBFBF2] p-6 sm:p-10">
          <PencilFrame />
          <div className="relative z-10">
            <h2 className="text-xl font-semibold">Sig hej!</h2>
            <p className="mt-2 text-sm text-muted-foreground">
              Har du spørgsmål, har du spottet en flaske, vi mangler, eller
              ser en pris forkert ud? Så skriv endelig. Min kontaktformular
              er under opbygning, indtil da kan du fange mig i en af
              butikkerne med et spørgsmål.
            </p>
            <div className="mt-6 grid gap-4 sm:grid-cols-2" aria-hidden="true">
              <input
                disabled
                type="text"
                placeholder="Dit navn"
                className="rounded-[2px] border border-muted-foreground/30 bg-white px-4 py-3 text-sm text-muted-foreground"
              />
              <input
                disabled
                type="email"
                placeholder="Din e-mail"
                className="rounded-[2px] border border-muted-foreground/30 bg-white px-4 py-3 text-sm text-muted-foreground"
              />
              <textarea
                disabled
                rows={4}
                placeholder="Din besked..."
                className="rounded-[2px] border border-muted-foreground/30 bg-white px-4 py-3 text-sm text-muted-foreground sm:col-span-2"
              />
            </div>
            <p className="mt-4 text-xs text-muted-foreground">
              Formularen er på vej – indtil den er aktiv, kan du ikke sende
              beskeder herfra.
            </p>
          </div>
        </article>
      </section>

      <div className="mt-12">
        <Link
          href="/"
          className="-rotate-1 inline-block rounded-[2px] bg-foreground px-6 py-3 text-sm font-medium text-background shadow-[2px_3px_0_rgba(17,17,17,0.15)] transition-transform hover:rotate-0 hover:bg-pencil-accent"
        >
          Tilbage til kataloget
        </Link>
      </div>
    </main>
  );
}
