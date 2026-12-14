import Link from "next/link";
import { FilterSelects } from "@/components/filter-selects";

/**
 * Slank topmenu til navigation. Brandet (logoet) vises IKKE her —
 * forsiden ejer det store logo i hero'en (Jonas' valg 2026-12-07),
 * så menuen er ren navigation på tværs af siderne.
 *
 * Menupunkter er stylet som "Månedens fund"-stemplet: roteret
 * orange kasse med uppercase + tracking (Jonas' valg 2026-12-07).
 * Ved hover retter stemplet sig op — den lille legende detalje
 * gør menuen genkendelig som del af blyant-universet.
 *
 * Bevidst minimal i dag ("Kategorier" m.fl. kommer i en senere etape),
 * strukturen er klar til at tilføje flere links uden layout-ombygning.
 * Ingen burgermenu: med ét-to links er synlige links bedre end at gemme dem.
 */
export function SiteHeader() {
  return (
    <header className="bg-[#FBFBF2]">
      <div className="mx-auto flex max-w-5xl items-center justify-end px-4 pt-10 pb-3">
        <nav className="flex flex-wrap items-center justify-end gap-3">
          {/* Land- og pris-filter (kun på forsiden) — dropdowns, så
              chip-rækken ikke æder pladsen. Til venstre for menupunktet. */}
          <FilterSelects />
          <Link
            href="/om"
            className="inline-block -rotate-2 rounded-[2px] border-2 border-pencil-accent/80 px-3 py-0.5 text-[11px] font-bold tracking-[2px] text-pencil-accent uppercase transition-transform hover:rotate-0"
          >
            Om Romkataloget
          </Link>
        </nav>
      </div>
    </header>
  );
}
