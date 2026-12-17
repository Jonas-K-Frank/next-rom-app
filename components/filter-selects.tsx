"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { usePathname } from "next/navigation";
import type { ProductListItem } from "@/lib/data/products";
import { PencilFrame } from "@/components/pencil-frame";
import {
  PRICE_BUCKETS,
  priceBucketFromKey,
} from "@/components/filter-bar";

/**
 * Land- og pris-filtre til topmenuen (kun på forsiden).
 * Stylet i blyant-universet: lukket knap = roteret stempel à la
 * "Om Romkataloget"-menupunktet, åbent panel = PencilFrame-kort i
 * "Månedens fund"-stil (standard-stregtryk, rounded-lg, papir-baggrund,
 * let rotation) — INGEN OS-standard dropdown.
 *
 * Filter-tilstanden styres af URL-parametre (?land=...&pris=...), så
 * filtre kan deles og bookmarkes. URL'en behandles som en EKSTERN
 * butik via useSyncExternalStore: dropdowns skriver med
 * history.replaceState + FILTERS_EVENT, og ALLE komponenter (også
 * forsiden) abonnerer og re-renderer automatisk — ingen setState-i-
 * effekt og ingen render-refs (de to mønstre fejler ESLint).
 *
 * Lande-listen hentes fra /api/katalog (browser-cachet i 1 time,
 * samme kald som forsiden allerede laver — ingen ny serverlast).
 */

export const FILTERS_EVENT = "rom-filters";

// --- URL'en som ekstern butik -------------------------------------------

// Snapshot: rå query-streng (stabil sammenligning med Object.is).
export function getFiltersSnapshot(): string {
  return window.location.search;
}

// Abonnement: headerens dropdowns annoncerer via FILTERS_EVENT;
// popstate dækker browserens tilbage-knap (replaceState laver ingen
// historik-poster af sig selv).
export function subscribeFilters(callback: () => void): () => void {
  window.addEventListener(FILTERS_EVENT, callback);
  window.addEventListener("popstate", callback);
  return () => {
    window.removeEventListener(FILTERS_EVENT, callback);
    window.removeEventListener("popstate", callback);
  };
}

// Fortolkning af query-streng til filterværdier.
export function parseFilters(query: string): {
  country: string | null;
  price: string | null;
} {
  const params = new URLSearchParams(query);
  const land = params.get("land");
  const pris = params.get("pris");
  return {
    country: land || null,
    price: pris && priceBucketFromKey(pris) ? pris : null,
  };
}

export function writeFiltersToUrl(country: string | null, price: string | null) {
  try {
    const params = new URLSearchParams();
    if (country) params.set("land", country);
    if (price) params.set("pris", price);
    const search = params.toString();
    window.history.replaceState(
      null,
      "",
      `${window.location.pathname}${search ? `?${search}` : ""}`,
    );
  } catch {
    // replaceState utilgængelig - filtre fungerer stadig lokalt
  }
  window.dispatchEvent(new Event(FILTERS_EVENT));
}

// --- Dropdown-komponent ---------------------------------------------------

// Lukket stempel-knap: samme stil som "Om Romkataloget"-menupunktet.
// Åbent panel: PencilFrame-kort i "Månedens fund"-stil med streg-
// tegnede options — den eneste OS-native dropdown er vejen til
// layout-fremmed elementer.
function StampDropdown({
  label,
  allLabel,
  value,
  valueLabel,
  options,
  onSelect,
  onClear,
  rotate,
}: {
  label: string;
  allLabel: string;
  value: string | null;
  valueLabel: string | null;
  options: Array<{ value: string; label: string }>;
  onSelect: (value: string) => void;
  onClear: () => void;
  rotate: "left" | "right";
}) {
  const [open, setOpen] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);

  // Luk ved klik udenfor eller Escape — klassisk adfærd, brugeren
  // forventer det fra alle dropdowns, native såvel som specialbyggede.
  useEffect(() => {
    if (!open) return;
    const onPointerDown = (e: PointerEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("pointerdown", onPointerDown);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("pointerdown", onPointerDown);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  const rotateClass = rotate === "left" ? "-rotate-2" : "rotate-[0.5deg]";

  return (
    <div ref={rootRef} className="relative">
      <button
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        onClick={() => setOpen((prev) => !prev)}
        className={`inline-flex items-center gap-1.5 rounded-[2px] border-2 px-3 py-0.5 text-[11px] font-bold tracking-[2px] uppercase transition-transform ${
          valueLabel
            ? "border-pencil-accent bg-pencil-accent text-background"
            : "border-pencil-accent/80 text-pencil-accent hover:rotate-0"
        } ${open ? "rotate-0" : rotateClass}`}
      >
        {label}
        {valueLabel && (
          <span className="font-normal normal-case tracking-normal">
            · {valueLabel}
          </span>
        )}
        <span
          aria-hidden="true"
          className={`text-[9px] transition-transform ${open ? "rotate-180" : ""}`}
        >
          ▼
        </span>
      </button>

      {open && (
        <div
          role="listbox"
          aria-label={label}
          className="absolute right-0 top-[calc(100%+10px)] z-50 w-56"
        >
          {/* Kort i "Månedens fund"-stil: PencilFrame med standard-tryk
              (tynde streger, blyant-følelsen bor i krus og kurver),
              rounded-lg-clip af hjørnerne, papir-baggrund, let rotation.
              pencil-panel-clip klipper den hvide sliver under stregen. */}
          <div className="pencil-panel-clip relative -rotate-[0.5deg] rounded-lg bg-[#FBFBF2]">
            <div className="absolute inset-0 z-0">
              <PencilFrame />
            </div>
            <div className="pencil-scroll-mask relative z-10 max-h-56 overflow-y-auto py-3 pb-5">
              <button
                type="button"
                role="option"
                aria-selected={value === null}
                onClick={() => {
                  onClear();
                  setOpen(false);
                }}
                className={`block w-full px-5 py-1.5 text-left text-[12px] uppercase tracking-[1px] transition-colors hover:text-pencil-accent ${
                  value === null
                    ? "font-bold text-pencil-accent"
                    : "text-foreground/80"
                }`}
              >
                {allLabel}
              </button>
              {options.map((option) => {
                const selected = value !== null && option.value === value;
                return (
                  <button
                    key={option.value}
                    type="button"
                    role="option"
                    aria-selected={selected}
                    onClick={() => {
                      onSelect(option.value);
                      setOpen(false);
                    }}
                    className={`flex w-full items-center justify-between px-5 py-1.5 text-left text-[12px] uppercase tracking-[1px] transition-colors hover:text-pencil-accent ${
                      selected
                        ? "font-bold text-pencil-accent"
                        : "text-foreground/80"
                    }`}
                  >
                    {option.label}
                    {selected && <span aria-hidden="true">✓</span>}
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// --- Header-indsats -------------------------------------------------------

export function FilterSelects() {
  const pathname = usePathname();
  // URL som ekstern butik: værdierne ER query-strengen — ingen
  // lokal filter-state, ingen mount-effekt der sætter state.
  const query = useSyncExternalStore(
    subscribeFilters,
    getFiltersSnapshot,
    () => "",
  );
  const { country, price } = parseFilters(query);

  const [countries, setCountries] = useState<string[]>([]);

  // Kun forsiden har filtre — dropdowns hører hjemme dér.
  const onFrontPage = pathname === "/";

  // Hent lande-listen fra kataloget (browser-cachet, kun på forsiden).
  // setState sker i fetch'ens async-callback, ikke i effekt-kroppen.
  useEffect(() => {
    if (!onFrontPage || countries.length > 0) return;
    fetch("/api/katalog")
      .then((res) => res.json() as Promise<ProductListItem[]>)
      .then((products) => {
        const counts = new Map<string, number>();
        for (const product of products) {
          if (!product.country) continue;
          counts.set(product.country, (counts.get(product.country) ?? 0) + 1);
        }
        setCountries(
          [...counts.entries()]
            .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0], "da"))
            .map(([name]) => name),
        );
      })
      .catch(() => {
        // Kataloget kunne ikke hentes - dropdownen vises bare uden lande
      });
  }, [onFrontPage, countries.length]);

  if (!onFrontPage) return null;

  const priceLabel = price
    ? (priceBucketFromKey(price)?.label ?? null)
    : null;

  return (
    <div className="flex flex-wrap items-center gap-3">
      <StampDropdown
        label="Land"
        allLabel="Alle lande"
        value={country}
        valueLabel={country}
        options={countries.map((name) => ({ value: name, label: name }))}
        onSelect={(value) => writeFiltersToUrl(value || null, price)}
        onClear={() => writeFiltersToUrl(null, price)}
        rotate="left"
      />
      <StampDropdown
        label="Pris"
        allLabel="Alle priser"
        value={price}
        valueLabel={priceLabel}
        options={PRICE_BUCKETS.map((bucket) => ({
          value: bucket.key,
          label: bucket.label,
        }))}
        onSelect={(value) => writeFiltersToUrl(country, value || null)}
        onClear={() => writeFiltersToUrl(country, null)}
        rotate="right"
      />
    </div>
  );
}
