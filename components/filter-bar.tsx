/**
 * Fælles filter-konstanter: pris-intervaller og opslag af bucket pr. URL-nøgle.
 * UI'et ligger i topmenuens dropdowns (components/filter-selects.tsx),
 * filtreringen i app/HomeClient.tsx — begge bruger disse definitioner.
 *
 * Nøglerne er URL-kontrakt (?pris=200-500): må ALDRIG ændres uden
 * redirect-omtanke, hvis nogen har bookmarket et filter.
 */

export const PRICE_BUCKETS = [
  { key: "under-200", label: "Under 200 kr.", min: 0, max: 200 },
  { key: "200-500", label: "200-500 kr.", min: 200, max: 500 },
  { key: "500-1000", label: "500-1.000 kr.", min: 500, max: 1000 },
  { key: "over-1000", label: "Over 1.000 kr.", min: 1000, max: Infinity },
] as const;

export function priceBucketFromKey(key: string | null) {
  if (!key) return null;
  return PRICE_BUCKETS.find((bucket) => bucket.key === key) ?? null;
}
