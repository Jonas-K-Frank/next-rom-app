"use client";
import { useState, useEffect, useSyncExternalStore, useRef } from "react";
import type { MouseEvent } from "react";
import Link from "next/link";
import { ProductCard } from "@/components/product-card";
import { MonthlyFindModule } from "@/components/monthly-find";
import { Hero } from "@/components/hero";
import { SearchField } from "@/components/search-field";
import { priceBucketFromKey } from "@/components/filter-bar";
import {
  subscribeFilters,
  getFiltersSnapshot,
  parseFilters,
} from "@/components/filter-selects";
import { parsePriceQuery } from "@/lib/search/query";
import type { ProductListItem, MonthlyFind, CatalogStats } from "@/lib/data/products";

const PAGE_SIZE = 48;

export default function Home({
  monthlyFind,
  catalogStats,
}: {
  monthlyFind: MonthlyFind | null;
  catalogStats: CatalogStats;
}) {
  const [searchQuery, setSearchQuery] = useState("");
  const [visibleCount, setVisibleCount] = useState(PAGE_SIZE);
  const [products, setProducts] = useState<ProductListItem[] | null>(null);
  const pendingScroll = useRef<number | null>(null);

  // Filtre (land + pris) styres af URL-parametre (?land=...&pris=...) og
  // læses via useSyncExternalStore: filters-dropdownene skriver URL'en
  // (history.replaceState + event), forsiden abonnerer og filtrerer.
  // Server-snapshot er tom streng = ingen filtre i SSR/HTML.
  const filterQuery = useSyncExternalStore(
    subscribeFilters,
    getFiltersSnapshot,
    () => "",
  );
  const { country: selectedCountry, price: activePriceKey } =
    parseFilters(filterQuery);

  // Nyt filter = start forfra i listen (som ved ny søgning). Justering
  // af state under render er Reacts anbefalede mønster for "nulstil når
  // noget afledt ændrer sig" — uden setState-i-effekt (ESlint-renere).
  const [lastFilterQuery, setLastFilterQuery] = useState<string | null>(null);
  if (lastFilterQuery !== filterQuery) {
    setLastFilterQuery(filterQuery);
    setVisibleCount(PAGE_SIZE);
  }

  // Hent kataloget i baggrunden efter første rendering, så HTML-dokumentet
  // kan holdes lille. Søgning aktiveres, når kataloget er ankommet.
  useEffect(() => {
    fetch("/api/katalog")
      .then((res) => res.json() as Promise<ProductListItem[]>)
      .then((data) => setProducts(data))
      .catch(() => {
        // Fallback: ingen katalog - fejlbesked vises i stedet for grid
      });
  }, []);
  // Spejl af aktuel tilstand - opdateres ved HVERT render (ikke i effekter),
  // så alle gemninger altid ser de nyeste værdier.
  const stateRef = useRef({ count: visibleCount, search: searchQuery });
  stateRef.current = { count: visibleCount, search: searchQuery };

  // Gem tilstand (antal kort + søgning). Scroll-position gemmes separat.
  // NB: Der gemmes ALDRIG ved afrejse - Next.js scroller til toppen FØR unmount,
  // så en gemning dér ville fange position 0 i stedet for den reelle position.
  const saveView = () => {
    try {
      sessionStorage.setItem("rom-view", JSON.stringify(stateRef.current));
    } catch {
      // sessionStorage utilgængelig - ignorér
    }
  };

  // Genopret visningstilstand (antal "Vis flere"-klik + scroll) ved tilbage-nav.
  // SPA-tilbage-nav (samme dokument) har navigationstype "navigate"/"reload",
  // så tilbage-knappen på PDP sætter flaget "rom-returning" i stedet.
  useEffect(() => {
    let isReturning = false;
    try {
      isReturning = sessionStorage.getItem("rom-returning") === "1";
      sessionStorage.removeItem("rom-returning");
    } catch {
      // ignorér
    }
    if (!isReturning) {
      // Frisk besøg eller genindlæsning: start forfra og ryd gammel tilstand
      try {
        sessionStorage.removeItem("rom-view");
        sessionStorage.removeItem("rom-scrollY");
      } catch {
        // ignorér
      }
      return;
    }
    try {
      const raw = sessionStorage.getItem("rom-view");
      const rawScroll = sessionStorage.getItem("rom-scrollY");
      const savedScroll = rawScroll ? Number(rawScroll) : 0;
      if (raw) {
        const saved = JSON.parse(raw) as { count?: number; search?: string };
        if (typeof saved.count === "number" && saved.count > PAGE_SIZE) {
          pendingScroll.current = savedScroll > 0 ? savedScroll : null;
          setVisibleCount(saved.count);
        } else if (savedScroll > 0) {
          pendingScroll.current = savedScroll;
        }
        if (typeof saved.search === "string" && saved.search) {
          setSearchQuery(saved.search);
        }
      }
    } catch {
      // Intet gyldigt at genoprettede - start fra toppen som normalt
    }
  }, []);

  // Gem ved tilstandsændring (nye kort/ny søgning) - stateRef er altid frisk her
  useEffect(() => {
    saveView();
  }, [visibleCount, searchQuery]);

  // Gem scroll-position i KLIK-ØJEBLIKKET på et produkt-link.
  // Kontinuerlig scroll-gemning dur ikke: Next.js scroller til toppen ved
  // navigation, MENS forsiden stadig er mounted, og en scroll-lytter ville
  // da gemme 0 hen over den reelle position. Der gemmes derfor kun her.
  const saveScrollOnNavigate = (e: MouseEvent<HTMLElement>) => {
    if ((e.target as HTMLElement).closest("a")) {
      try {
        sessionStorage.setItem("rom-scrollY", String(window.scrollY));
      } catch {
        // ignorér
      }
    }
  };

  // Scroll til gemt position FØRST når kortene er renderet (dokumentet højt nok)
  useEffect(() => {
    if (pendingScroll.current === null) return;
    const target = pendingScroll.current;
    const maxWait = Date.now() + 4000;

    const attempt = () => {
      // Vent til dokumentet faktisk er højt nok til at række målet
      if (document.documentElement.scrollHeight > target + 100 || Date.now() > maxWait) {
        window.scrollTo(0, target);
        pendingScroll.current = null;
        // GUARD: Next.js kan selv scrolle (fx til toppen) EFTER vores
        // restore, hvilket var en mistænkt årsag til, at brugeren "landede
        // længere oppe". Hold derfor fast i målet i kort tid bagefter og
        // ret til, hvis noget flytter viewen - men giv op med det samme,
        // hvis brugeren selv scroller.
        let guardActive = true;
        const cancelGuard = () => { guardActive = false; };
        window.addEventListener("wheel", cancelGuard, { passive: true });
        window.addEventListener("touchmove", cancelGuard, { passive: true });
        window.addEventListener("keydown", cancelGuard);
        const guardUntil = Date.now() + 1500;
        const guard = () => {
          if (!guardActive || Date.now() > guardUntil) {
            window.removeEventListener("wheel", cancelGuard);
            window.removeEventListener("touchmove", cancelGuard);
            window.removeEventListener("keydown", cancelGuard);
            return;
          }
          if (Math.abs(window.scrollY - target) > 50) {
            window.scrollTo(0, target);
          }
          requestAnimationFrame(guard);
        };
        requestAnimationFrame(guard);
      } else {
        requestAnimationFrame(attempt);
      }
    };
    requestAnimationFrame(attempt);
  }, [visibleCount, searchQuery]);

  const handleSearchChange = (query: string) => {
    setSearchQuery(query);
    setVisibleCount(PAGE_SIZE);
  };

  const allProducts = products ?? [];
  const catalogLoaded = products !== null;

  const hasActiveFilters =
    selectedCountry !== null || activePriceKey !== null;

  const activeBucket = priceBucketFromKey(activePriceKey);
  const activeBucketRange = activeBucket
    ? { min: activeBucket.min, max: activeBucket.max }
    : null;

  const filteredProducts = allProducts.filter((product) => {
    // Filtre gælder ALLE produkter (også uden søgetekst)
    if (selectedCountry !== null && product.country !== selectedCountry) {
      return false;
    }
    if (
      activeBucketRange &&
      (product.lowestPrice < activeBucketRange.min ||
        product.lowestPrice >= activeBucketRange.max)
    ) {
      return false;
    }
    // Søgetekst med evt. pris-del adskilt: teksten matches mod
    // produktfelterne, pris-delen mod lowestPrice (fx "rom under 500"
    // = tekstsøgning "rom" OG pris maks 500).
    const { text: query, min: priceMin, max: priceMax } =
      parsePriceQuery(searchQuery);
    if (priceMin !== null && product.lowestPrice < priceMin) return false;
    if (priceMax !== null && product.lowestPrice >= priceMax) return false;
    if (!query) return true;
    // Ordvis matching: ALLE ord skal findes ét eller andet sted i
    // produktets felter — "jamaica rom" matcher dermed et produkt,
    // hvor "jamaica" står i land-feltet og "rom" i navnet/kategorien,
    // selvom ingen ét felt indeholder hele sætningen.
    const haystack =
      `${product.name} ${product.brand ?? ""} ${product.category ?? ""} ${product.country ?? ""}`.toLowerCase();
    return query.split(" ").every((word) => haystack.includes(word));
  });

  const useFilteredList = Boolean(searchQuery) || hasActiveFilters;
  const displayedProducts = (useFilteredList ? filteredProducts : allProducts).slice(
    0,
    visibleCount,
  );
  const totalMatching = useFilteredList ? filteredProducts.length : allProducts.length;
  const remaining = totalMatching - displayedProducts.length;

  return (
    <main className="flex w-full flex-1 flex-col" onClickCapture={saveScrollOnNavigate}>
      <Hero stats={catalogStats} />
      
      <div className="mx-auto w-full max-w-5xl flex-1 px-4 pb-10">
        {/* Sticky søgebar: følger med ved scroll, så man altid kan søge.
            -mx-4 px-4 så baggrunden dækker hele containerbredden
            (kort ville ellers skimte igennem i side-margenerne). */}
        <div className="sticky top-0 z-30 -mx-4 bg-[#FBFBF2] px-4 py-4">
          <SearchField searchQuery={searchQuery} onSearchChange={handleSearchChange} />
          {/* Land- og pris-filtre er FJERNET (Jonas' valg 2026-12-21):
              søgeboksen kan det hele nu: land, kategori, brand og pris
              (fx "Jamaica under 500 kr."). URL-filtrene (?land=...&pris=...)
              virker stadig for gamle bookmarks, men der er ingen UI mere.
              Lærebog til brugeren: eksemplet herunder viser pris-mønstrene. */}
          <p className="mt-3 text-sm text-muted-foreground">
            Søg på navn, land, kategori eller pris: fx <span className="text-foreground font-medium">»Jamaica under 500 kr.«</span>, <span className="text-foreground font-medium">»rom mellem 200 og 400 kr.«</span> eller <span className="text-foreground font-medium">»Cuba rom til 500 kr.«</span>
          </p>
        </div>

        <div className={`transition-all duration-500 overflow-hidden ${useFilteredList ? "max-h-0 opacity-0 mb-0" : "max-h-[500px] opacity-100 mb-6"}`}>
          {monthlyFind && <MonthlyFindModule find={monthlyFind} stats={catalogStats} />}
        </div>

        {!catalogLoaded ? (
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3" aria-label="Indlæser kataloget">
            {Array.from({ length: 6 }).map((_, i) => (
              <div key={i} className="rounded-[2px] border-2 border-dashed border-muted-foreground/30 bg-muted/40 p-4 animate-pulse">
                <div className="mx-auto h-32 w-24 bg-muted-foreground/10" />
                <div className="mt-3 h-4 w-3/4 bg-muted-foreground/10" />
                <div className="mt-2 h-4 w-1/3 bg-muted-foreground/10" />
              </div>
            ))}
          </div>
        ) : displayedProducts.length === 0 ? (
          <p className="text-muted-foreground text-sm py-4">
            {searchQuery
              ? `Ingen produkter fundet for "${searchQuery}"`
              : hasActiveFilters
                ? "Ingen rom matcher dine filtre. Prøv eventuelt at udvide søgningen."
                : "Kataloget kunne ikke indlæses. Prøv at genindlæse siden."}
          </p>
        ) : (
          <>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {displayedProducts.map((product) => (
                <ProductCard key={product.id} product={product} />
              ))}
            </div>
            {remaining > 0 && (
              <div className="mt-8 flex flex-col items-center gap-2">
                <button
                  type="button"
                  onClick={() => setVisibleCount((count) => count + PAGE_SIZE)}
                  className="-rotate-1 rounded-[2px] bg-foreground px-6 py-3 text-sm font-medium text-background shadow-[2px_3px_0_rgba(17,17,17,0.15)] transition-transform hover:rotate-0 hover:bg-pencil-accent"
                >
                  Vis flere rom {remaining > 0 ? `(${remaining} tilbage)` : ""}
                </button>
                <p className="text-xs text-muted-foreground">
                  Viser {displayedProducts.length} af {totalMatching} rom
                </p>
              </div>
            )}
          </>
        )}

        {/* Diskret footer: link til Om-siden (troværdighed, f.eks. for søgemaskiner og nysgerrige besøgende). */}
        <footer className="mt-16 border-t border-muted-foreground/20 pt-6 text-center">
          <Link href="/om" className="text-sm text-muted-foreground underline-offset-4 transition-colors hover:text-foreground hover:underline">
            Om Romkataloget
          </Link>
        </footer>
      </div>
    </main>
  );
}
