"use client";

import { useEffect, useRef, useState } from "react";
import { usePathname } from "next/navigation";
import type { ProductListItem } from "@/lib/data/products";
import { PencilFrame } from "@/components/pencil-frame";
import {
  PRICE_BUCKETS,
  priceBucketFromKey,
} from "@/components/filter-bar";

/**
 * Land- og pris-filtre til topmenuen (kun på forsiden).
 * Stylet som blyant-universet: lukket knap = roteret stempel à la
 * "Om Romkataloget"-menupunktet, åbent panel = PencilFrame-kort
 * (INGEN OS-standard dropdown). Filter-tilstanden styres af
 * URL-parametre (?land=...&pris=...), så filtre kan deles og
 * bookmarkes. Headeren ejer URL'en: ved ændring skrives den med
 * history.replaceState (ingen navigation, ingen scroll-reset) og
 * der dispatches FILTERS_EVENT, som forsiden lytter efter.
 *
 * Lande-listen hentes fra /api/katalog (browser-cachet i 1 time,
 * samme kald som forsiden allerede laver — ingen ny serverlast).
 */

export const FILTERS_EVENT = "rom-filters";

export function readFiltersFromUrl(): {
  country: string | null;
  price: string | null;
} {
  try {
    const params = new URLSearchParams(window.location.search);
    const land = params.get("land");
    const pris = params.get("pris");
    return {
      country: land || null,
      price: pris && priceBucketFromKey(pris) ? pris : null,
    };
  } catch {
    return { country: null, price: null };
  }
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

// Lukket stempel-knap: samme stil som "Om Romkataloget"-menupunktet.
// Åbent panel: PencilFrame-kort med streg-tegnede options — den eneste
// OS-native dropdown er vejen til layout-fremmed elementer.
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
          {/* Håndstreget kort med hard skygge (CTA-stil fra forsiden) */}
          <div className="relative shadow-[3px_4px_0_rgba(17,17,17,0.15)]">
            <div className="absolute inset-0 z-0">
              <PencilFrame
                color="#262626"
                withFill={true}
                strokeWidthH={4}
                strokeWidthV={1.6}
                crumbleWidthH={1.2}
                crumbleWidthV={0.6}
              />
            </div>
            <div className="relative z-10 max-h-72 overflow-y-auto py-2">
              <button
                type="button"
                role="option"
                aria-selected={value === null}
                onClick={() => {
                  onClear();
                  setOpen(false);
                }}
                className={`block w-full px-4 py-1.5 text-left text-[12px] uppercase tracking-[1px] transition-colors hover:text-pencil-accent ${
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
                    className={`flex w-full items-center justify-between px-4 py-1.5 text-left text-[12px] uppercase tracking-[1px] transition-colors hover:text-pencil-accent ${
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

export function FilterSelects() {
  const pathname = usePathname();
  const [country, setCountry] = useState<string | null>(null);
  const [price, setPrice] = useState<string | null>(null);
  const [countries, setCountries] = useState<string[]>([]);

  // Kun forsiden har filtre — dropdowns hører hjemme dér.
  const onFrontPage = pathname === "/";

  // Læs filtre fra URL ved mount (delt/bookmarket URL lander direkte aktive)
  useEffect(() => {
    if (!onFrontPage) return;
    const filters = readFiltersFromUrl();
    setCountry(filters.country);
    setPrice(filters.price);
  }, [onFrontPage]);

  // Hent lande-listen fra kataloget (browser-cachet, kun på forsiden)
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

  const changeCountry = (value: string) => {
    setCountry(value || null);
    writeFiltersToUrl(value || null, price);
  };

  const changePrice = (value: string) => {
    setPrice(value || null);
    writeFiltersToUrl(country, value || null);
  };

  const clearCountry = () => {
    setCountry(null);
    writeFiltersToUrl(null, price);
  };

  const clearPrice = () => {
    setPrice(null);
    writeFiltersToUrl(country, null);
  };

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
        onSelect={changeCountry}
        onClear={clearCountry}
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
        onSelect={changePrice}
        onClear={clearPrice}
        rotate="right"
      />
    </div>
  );
}
