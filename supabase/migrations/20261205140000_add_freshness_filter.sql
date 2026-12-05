-- Friskheds-filter (2026-12-05, Jonas' beslutning): produkter uden en
-- prisobservation inden for de seneste 45 dage skjules fra forsiden.
-- Formål: butikker udfaser limited editions mellem runder; deres seneste
-- observation kan være ældre end current month med in_stock=TRUE, og uden
-- filter ville de stå frem med en forældet pris. Intet slettes — historik
-- og links bevares, viewet filtrerer blot.
--
-- NB: 45 dage giver god margin med en MÅNEDLIG runde (~30-35 dage). Bliver
-- runden forsinket mere end 45 dage, forsvinder produkter fra forsiden til
-- næste runde er kørt — accepteret af Jonas.

-- Laveste aktuelle pris pr. produkt: kræver in-stock OG observation <= 45 dage gammel.
create or replace view product_lowest_prices
with (security_invoker = true) as
select
  prl.product_id,
  min(lp.price) as lowest_price,
  count(distinct prl.retailer_id) as retailer_count,
  max(lp.price) as highest_price
from product_retailer_links prl
join latest_prices lp on lp.link_id = prl.id
where lp.in_stock
  and lp.scraped_at >= now() - interval '45 days'
group by prl.product_id;

-- Forhandlertælling i infolinjen skal følge samme friskhedsregel.
create or replace view catalog_stats
with (security_invoker = true) as
select
  (select count(*) from product_lowest_prices) as product_count,
  (select count(distinct prl.retailer_id)
     from product_retailer_links prl
     join latest_prices lp on lp.link_id = prl.id
     where lp.in_stock
       and lp.scraped_at >= now() - interval '45 days') as retailer_count;

-- Grants gensikres (vedligeholdelses-hygiejne; or replace bevarer dem normalt).
grant select on product_lowest_prices to anon, authenticated;
grant select on catalog_stats to anon, authenticated;

-- Kontrol (kør i SQL Editor efter):
--   1) De 13 stale Juuls-produkter skal være UDE af product_lowest_prices:
--      select count(*) from product_lowest_prices plp
--      join product_retailer_links prl on prl.product_id = plp.product_id
--      join retailers r on r.id = prl.retailer_id and r.name = 'Juuls Vine'
--      where prl.product_url like '%cdi-panama-dk-13-years-ps99%'
--         or prl.product_url like '%vale-royal-2006%';
--      -> forvent 0
--   2) Samletælling skal falde let (udsolgte+stale skjules, resten består):
--      select * from catalog_stats;
