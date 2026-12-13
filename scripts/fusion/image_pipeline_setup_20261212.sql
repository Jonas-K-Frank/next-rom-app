-- ============================================================
-- BILLED-PIPELINE SETUP (2026-12-12)
--
-- Formål: slippe for Vercels image-optimization-kvota (5.000
-- transformationer/mdr på Hobby — overskrides med 3.700+ produkter).
-- Fremover optimeres billederne LOKALT (scripts/optimize_images.py,
-- Pillow → 640px WebP) og serveres fra Supabase Storage (EU-CDN,
-- ingen transformationsomkostninger).
--
-- Denne SQL:
--  1) Tilføjer products.image_source_url (original butiks-URL
--     bevares til gen-scrapes og fejlretning)
--  2) Opretter offentlig storage-bucket 'product-images'
-- ============================================================

BEGIN;

ALTER TABLE products ADD COLUMN IF NOT EXISTS image_source_url text;

INSERT INTO storage.buckets (id, name, public)
VALUES ('product-images', 'product-images', true)
ON CONFLICT (id) DO NOTHING;

-- Kontrol
SELECT
  (SELECT count(*) FROM information_schema.columns
   WHERE table_name = 'products' AND column_name = 'image_source_url') AS kolonne_skal_vaere_1,
  (SELECT public FROM storage.buckets WHERE id = 'product-images') AS bucket_public_skal_vaere_true;

COMMIT;
