-- LANDE-PÅSTAND-VAGT (2026-12-21): finder produkter, hvor beskrivelsen påstår
-- et forkert oprindelsesland om et KENDT brand ("(landeadjektiv) rom"-mønster).
-- Afledt af 3 fejl på én dag (Abuelo "cubansk" x2 + Jonas' frontpage-fund).
--
-- Princip: landenævnelser om FADE ("amerikansk eg", "fransk eg", "spansk sherry")
-- er lovlige og fanges IKKE — kun direkte oprindelses-påstande "(adj) rom".
-- Brand-tabellen følger samme clear-cut-liste som gaten i generate_descriptions.ts
-- (komplekse brands som Bacardi/Matusalem/Malecon er bevidst udeladt).
--
-- Kør i Supabase når som helst; bør give 0 rækker. Sæt den på januar-rutinen.

WITH brands(brand, korrekt_land) AS (VALUES
    ('abuelo',            'panamansk'),
    ('zacapa',            'guatemalansk'),
    ('botran',            'guatemalansk'),
    ('flor de cana',      'nicaraguansk'),
    ('flor de caña',      'nicaraguansk'),
    ('centenario',        'costaricansk'),
    ('izalco',            'salvadoransk'),
    ('dictador',          'colombiansk'),
    ('barcelo',           'dominikansk'),
    ('barceló',           'dominikansk'),
    ('brugal',            'dominikansk'),
    ('macorix',           'dominikansk'),
    ('havana club',       'cubansk'),
    ('santiago de cuba',  'cubansk'),
    ('mulata',            'cubansk'),
    ('legendario',        'cubansk'),
    ('caney',             'cubansk'),
    ('santero',           'cubansk'),
    ('pampero',           'venezuelansk'),
    ('diplomatico',       'venezuelansk'),
    ('santa teresa',      'venezuelansk'),
    ('el dorado',         'guyansk'),
    ('hampden',           'jamaicansk'),
    ('appleton',          'jamaicansk'),
    ('foursquare',        'barbadisk'),
    ('mount gay',         'barbadisk'),
    ('clement',           'martiniquaisk'),
    ('rhum jm',           'martiniquaisk'),
    ('trois rivieres',    'martiniquaisk'),
    ('neisson',           'martiniquaisk'),
    ('saint james',       'martiniquaisk'),
    ('longueteau',        'guadeloupisk'),
    ('savanna',           'reunionsk'),
    ('old monk',          'indisk'),
    ('tanduay',           'filippinsk')
),
lande(adj) AS (VALUES
    ('cubansk'), ('panamansk'), ('nicaraguansk'), ('guatemalansk'),
    ('costaricansk'), ('salvadoransk'), ('honduransk'), ('colombiansk'),
    ('dominikansk'), ('venezuelansk'), ('guyansk'), ('jamaicansk'),
    ('barbadisk'), ('trinidadiansk'), ('martiniquaisk'), ('guadeloupisk'),
    ('reunionsk'), ('haitisk'), ('indisk'), ('filippinsk'),
    ('mexicansk'), ('brasiliansk'), ('peruviansk')
),
-- Brand-valg: TIDLIGST i navnet vinder (DISTINCT ON + position).
-- "Flor de Caña Centenario 18" → flor de cana (linje-navn, Nicaragua),
-- IKKE centenario (Ron Centenario, Costa Rica). "Ron Zacapa Centenario" → zacapa.
match AS (
    SELECT DISTINCT ON (p.id)
        p.id, p.name, p.slug, b.brand, b.korrekt_land, p.description
    FROM products p
    JOIN brands b ON p.name ILIKE '%' || b.brand || '%'
    WHERE p.description IS NOT NULL
    ORDER BY p.id, position(lower(b.brand) IN lower(p.name))
)
SELECT m.name, m.slug, m.brand, m.korrekt_land,
       string_agg(DISTINCT l.adj, ', ') AS fejlpastaatte_land
FROM match m
JOIN lande l ON m.description ~* ('(' || l.adj || ')\s+rom')
WHERE l.adj <> m.korrekt_land
GROUP BY m.name, m.slug, m.brand, m.korrekt_land
ORDER BY m.name;
