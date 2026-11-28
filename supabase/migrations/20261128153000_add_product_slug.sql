-- Pretty URL'er til produktsider: slug-kolonne i products.
-- Strategi: slug genereres af navnet (med samme rensning som appens
-- cleanDisplayName: volumen- og ABV-segmenter fjernes), gøres unik med
-- numerisk suffix ved kollisioner, og frysét ved insert via trigger.
-- Navnet må gerne ændres bagefter (fusioner!) – URL'en forbliver stabil.

-- NB: PostgreSQL bruger \y som word boundary (ikke \b som PCRE/JS).
-- Diakritiske tegn (ñ, å, é …) håndteres af unaccent-extensionen.
create extension if not exists unaccent;

create or replace function romkat_slugify(product_name text)
returns text
language sql
immutable
as $$
  select coalesce(
    nullif(
      btrim(
        regexp_replace(
          regexp_replace(
            regexp_replace(
              regexp_replace(
                lower(unaccent(product_name)),
                '(\s*\d+([.,]\d+)?\s*(x\s*\d+([.,]\d+)?\s*)?(cl|ml|liter|l)\y)+',
                '', 'gi'
              ),
              '(\s*\d+([.,]\d+)?\s*%)+(\s*vol\y)?',
              '', 'gi'
            ),
            '(\s*\d+([.,]\d+)?\s*vol\y)+',
            '', 'gi'
          ),
          '[^a-z0-9]+', '-', 'g'
        ),
        '-'
      ),
      ''
    ),
    'produkt'
  );
$$;

-- 2) Kolonnen
alter table products add column if not exists slug text;

-- 3) Backfill: slug ud fra navn
update products
set slug = romkat_slugify(name)
where slug is null;

-- 4) Backfill: gør kollisioner unikke med numerisk suffix (-2, -3, …)
with ranked as (
  select
    id,
    slug,
    row_number() over (partition by slug order by id) - 1 as rn
  from products
)
update products p
set slug = r.slug || case when r.rn > 0 then '-' || r.rn else '' end
from ranked r
where p.id = r.id;

-- 5) Fremtidige inserts: trigger tildeler slug automatisk, hvis ikke
--    en er angivet. Triggeren kører IKKE ved update af navn – med vilje.
create or replace function romkat_assign_product_slug()
returns trigger
language plpgsql
as $$
declare
  base_slug text;
  candidate_slug text;
  suffix int := 1;
begin
  if new.slug is null or new.slug = '' then
    base_slug := romkat_slugify(new.name);
    candidate_slug := base_slug;
    while exists (select 1 from products where slug = candidate_slug) loop
      suffix := suffix + 1;
      candidate_slug := base_slug || '-' || suffix;
    end loop;
    new.slug := candidate_slug;
  end if;
  return new;
end;
$$;

drop trigger if exists set_product_slug on products;
create trigger set_product_slug
  before insert on products
  for each row execute function romkat_assign_product_slug();

-- 6) Sikkerhedsnet: slug skal altid være sat og unik
alter table products alter column slug set not null;
create unique index if not exists products_slug_key on products (slug);
