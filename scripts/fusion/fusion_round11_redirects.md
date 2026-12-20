# Fusion runde 11 — Diplomatico Reserva Exclusiva-rydning (2026-12-20)

**Baggrund:** Jonas rapporterede prisfejl på https://romkataloget.dk/produkt/diplomatico-reserva-exclusiva (viste 35 cl/40%, 636 kr. fra LG Whisky). Diagnose: familien var fragmenteret i 8 produkter. LG's PDP (verificeret via Jonas's CleanShot 20.12.2026): 35 cl / 40% / 199 kr. — så DB's 350 ml var korrekt, men prisen 636 kr. (scrapet 12.12) var en fejscrape.

## Klynger (2) og tabere (6) — produkter 3.535 → 3.529

### Klynge 1 — 70 cl (keeper: `diplomatico-reserva-exclusiva-ron-antiguo-1`)
| Taber-slug | Butik | Evidens |
|---|---|---|
| `diplomatico-reserva-exclusiva-2` | Vordingborg Vinhandel | URL: `.../diplomatico-reserva-exclusiva-70-cl/`, 399 kr. (20.12) |
| `diplomatico-reserva-exclusiva-gb` | HJ Hansen Vin | 700 ml / 40% (8.11) |
| `diplomatico-reserva-exclusiva-rum` | Hr. Skov | 399 kr. = 70 cl-prisleje (35 cl ligger ~199 kr.), 20.12 |

Keeper = 700 ml / 40% / billede / 8.11 / **14 links**. Tiebreaker tilføjet i runde 11-script: `-gb` er også skabt 8.11 med fulde data; link-antal (SIDSTE kriterium) afgør til fordel for `-ron-antiguo-1`.

### Klynge 2 — 35 cl (keeper: `diplomatico-reserva-exclusiva-ron-antiguo`)
| Taber-slug | Butik | Evidens |
|---|---|---|
| `diplomatico-reserva-exclusiva` | LG Whisky | 350 ml / 40%, PDP verificeret: 35 cl / 199 kr. |
| `diplomatico-reserva-exclusiva-fl-35` | Barlife | "FL 35" = 35 cl-format (6.12) |
| `mini-diplomatico-reserva-exclusiva-rum` | (Shopify-shop) | 350 ml (7.11) |

Keeper = 350 ml / 40% / billede / 8.11 — slår LG-rækken (samme data, yngre 12.12) og `mini-...` (ABV NULL). NB: `mini-...` er 35 cl trods navnet, IKKE 5 cl-minituren.

## Ikke berørt
- `diplomatico-reserva-exclusiva-mini` (5 cl) og magnum 3 L = korrekte separate formater.

## LG-fejlpris-rettelse
Efter fusionen indsættes en ny pris-række på LG's link (nu i 35 cl-keeperen): 199,00 kr., in_stock=true, scraped_at=now(). Den fejscrapede 636-kr.-række (12.12) bevares i historikken. Januar-scrapen (ca. 5. jan) bekræfter automatisk.

## Redirects (6 par) — fanges i romkat_redirects_20261220 af scriptet
| Taber | Keeper |
|---|---|
| `diplomatico-reserva-exclusiva-2` | `diplomatico-reserva-exclusiva-ron-antiguo-1` |
| `diplomatico-reserva-exclusiva-gb` | `diplomatico-reserva-exclusiva-ron-antiguo-1` |
| `diplomatico-reserva-exclusiva-rum` | `diplomatico-reserva-exclusiva-ron-antiguo-1` |
| `diplomatico-reserva-exclusiva` | `diplomatico-reserva-exclusiva-ron-antiguo` |
| `diplomatico-reserva-exclusiva-fl-35` | `diplomatico-reserva-exclusiva-ron-antiguo` |
| `mini-diplomatico-reserva-exclusiva-rum` | `diplomatico-reserva-exclusiva-ron-antiguo` |

Alle 6 er også tilføjet i next.config.ts (runde 11-blok, 403 → 409 redirect-sources).

## Kø efter runde 11
PDP-tjek: Barlife Ron Quorhum Encanto FL 70 + Spitus' 4 blokerede PDP'er → Østerbro-resten → januar-scrape (verificér LG 199 + 40,5-cl-slug-mysteriet) → deploy-bundt (runde 9-tilskud + runde 10 + runde 11 + evt. Hr. Skov remotePatterns) → K2-K4 → GSC.
