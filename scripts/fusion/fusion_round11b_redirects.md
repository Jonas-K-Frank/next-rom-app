# Fusion runde 11b — El Dorado 12 års/years (2026-12-21)

**Baggrund:** Jonas faldt over "El Dorado 12 års" (2 forhandlere, 399 kr.) og "El Dorado 12 years" (8 forhandlere, 349 kr.) som separate produkter. Årsag: "år vs. years"-systematikken — ryddet én gang i runde 6-supplement, men genplantet af Etape 3-importen, fordi `normalize_name_v2` stadig ikke normaliserer år-ord. Jonas-krav: "fixet en gang for alle."

## Klynge (1) / tabere (2) — produkter 3.529 → 3.527

| Medlem | Data | Rolle |
|---|---|---|
| `el-dorado-12-years` | 700 ml / 40% / billede / 8.11 / 11 links | **Keeper** (vinder på alle kriterier) |
| `el-dorado-12-ars-2` ("El Dorado 12 års 70 cl") | 700 ml / ABV NULL / 20.12 / 2 links | Taber |
| `el-dorado-12-ar-rom` ("El Dorado 12 år Rom") | volumen NULL / 19.12 / 0 links | Taber (Etape 3-orphan, aldrig synlig) |

Ikke berørt: `el-dorado-12-y-o-i-gaveaeske-med-1-rom-glas` (kit-præcedens, separat).

## Systemisk fix (separate fil)
`scripts/fusion/normalize_name_v2_yearwords_20261221.sql`: `normalize_name_v2` v3 fjerner year-ord (`years?|års?|aars?|años?|anos?`) og `Y.O.`-varianter fra nøglen, så "12 år", "12 års", "12 years" og "12 Y.O." alle giver nøglen "el dorado 12". **Rækkefølge: audit-queryen køres og gennemgås FØRST** (v3 ændrer auto-fusionsnøglerne — runde 6-lærdommen), derefter CREATE OR REPLACE. `products.normalized_name` (v1) røres ikke.

## Redirects (2 par) — fanges i romkat_redirects_20261220 af scriptet + next.config.ts (410 sources, 0 dubletter)
| Taber | Keeper |
|---|---|
| `el-dorado-12-ars-2` | `el-dorado-12-years` |
| `el-dorado-12-ar-rom` | `el-dorado-12-years` |

## Kø
1. Jonas kører `fusion_round11b_el_dorado_12.sql` (frisk tab) → verifikation: 3.527 produkter, keeper 13 links
2. Jonas kører audit-queryen fra `normalize_name_v2_yearwords_20261221.sql` → paste til Vibe til gennemgang
3. Ved grøn listen: CREATE OR REPLACE (v3) køres
4. Commit + push + deploy (runde 11b-redirects)
5. TO-DO om automatisk fejldetektion (2026-12-20): år-ords-vagt overflødiggøres af v3, men prisanomali- og dublet-vagte består
