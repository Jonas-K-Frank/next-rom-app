"""Fælles hjælpere til Romkataloget-scrapere (månedlig opdatering).

Hver butiks-script bygger staging-rækker og skriver en færdig import-SQL-fil
til scripts/import/<shop>_import.sql via write_import_sql().

Vigtige regler (fra vidensbasen):
- in_stock må ALDRIG være NULL (prices.in_stock er NOT NULL): vælg TRUE/FALSE.
- Beskrivelser: erstat \\n med mellemrum (lim-ords-bug fra tidligere scrapes).
- URL-filter: /opskrift/ og /cocktail/ er IKKE produkter (Mojito-fælden).
- image_url skal altid have butikkens billededomæne med (remotePatterns).
- volume_cl i staging (centiliter); ABV som decimaltal (40 = 40%).
- SQL: apostroffer escapes ved fordobling, 0 NUL-bytes, semikolon-afslutning.
"""

import html as htmllib
import re
import sys
from datetime import datetime

# 'str | None'-syntaks kræver Python 3.10+ — giv en klar fejl i stedet for
# kryptisk "unsupported operand type(s) for |" fra system-python3.8 på Mac.
if sys.version_info < (3, 10):
    raise SystemExit(
        f"FEJL: Disse scrapere kræver Python 3.10+ (du kører {sys.version.split()[0]}). "
        "Brug Homebrew-Pythonen, fx: python3.11 scripts/scrape/<shop>.py"
    )

FORBIDDEN_URL_PARTS = ("/opskrift/", "/cocktail/")

# Multi-flaske-udelukkelse (Jonas' afgørelse 2026-12-07, Barlife-runden, udvidet
# 2026-12-12 efter rydning af 24 dovende kalender-/smagekasse-links i DB):
# kalendere, smagekasser og X-pak-flasker er ikke enkeltflasker.
# NB: gaveæske m/ 2 glas ER tilladt (Don Papa/Planteray/Brugal-aftalen) —
# filtrér KUN på antal-flasker-mønstret, ikke 'gaveæske' alene.
EXCLUDE_NAME = re.compile(
    r"julekalender|adventskalender|romjulekalender|christmas calendar"
    r"|smagekasse|gavekort|alkoholfri"
    r"|opskrift|blogindlæg|\bbog(?:en)?\b|\bbook\b"  # ikke-produkter (Whisky.dk/Uhrskov)
    r"|\b\d+\s*yo\s*\+"  # Silkevin: to romudtryk i én pakke
    r"|likør|liqueur|single malt whisky|sample pack|rum finish"
    r"|non-alcoholic|non alcoholic"
    r"|romkugler"  # konfekt, ikke rom (Østerbro 2026-12-19)
    r"|rum cream"  # fløde-likør, ikke rom (Bergs 2026-12-19, Kj&S-præcedens; Jonas-afgørelse)
    r"|\btorabhaig\b"  # skotsk SINGLE MALT-whisky, sneg sig ind i Gluds rom/likør-kategori 2026-12-20 (Whiskybase-verificeret)
    r"|smag, lyt"  # arrangement/billetsalg (Østerbro 2026-12-19)
    r"|[a-z0-9]\s*x\s*\d+\s*(cl|ml)\b",  # '6x10cl', '24 stk x 2cl', '3x20cl'
    re.I,
)


def filter_multi_bottle(rows: list[dict]) -> list[dict]:
    """Fjern ikke-produkter, multi-flasker og miniatureprøver på højst 10 cl."""
    kept, dropped = [], []
    for r in rows:
        volume = r.get("volume_cl")
        try:
            is_miniature = volume is not None and 0 < float(volume) <= 10
        except (TypeError, ValueError):
            is_miniature = False
        excluded = EXCLUDE_NAME.search(r.get("name") or "") or is_miniature
        (dropped if excluded else kept).append(r)
    for r in dropped:
        print(f"  Ekskluderet (produktfilter): {r.get('name')}")
    return kept


def is_product_url(url: str) -> bool:
    """False hvis URL peger på opskrifts-/cocktailsider (ikke produkter)."""
    return not any(part in (url or "").lower() for part in FORBIDDEN_URL_PARTS)


def clean_description(text: str | None) -> str | None:
    """Rens beskrivelse: \\n -> mellemrum, kollaps af whitespace, trim."""
    if not text:
        return None
    text = text.replace("\r", " ").replace("\n", " ")
    text = re.sub(r"\s+", " ", text).strip()
    return text or None


def sql_str(value: str | None) -> str:
    """Escape en tekst til SQL single-quoted literal. None -> NULL."""
    if value is None:
        return "NULL"
    value = value.replace("\x00", "").replace("'", "''")
    return "'" + value + "'"


def coerce_stock(value) -> bool:
    """in_stock: aldrig NULL. Ukendt -> FALSE (aftale: udsolgte skjules alligevel).
    NB: negative fraser FØRST — 'ikke på lager' indeholder 'på lager'."""
    if isinstance(value, bool):
        return value
    text = str(value or "").lower()
    if any(w in text for w in ("udsolgt", "ud solgt", "ikke på lager", "ikke pa lager", "out of stock", "forudbestil", "ikke på lager".lower())):
        return False
    if any(w in text for w in ("på lager", "pa lager", "in stock", "kun ", "få på lager", "få pa lager")):
        return True
    return False  # ukendt -> FALSE, aldrig NULL


def to_float(text: str | None) -> float | None:
    """Danske talformater: '329,95' -> 329.95, '1.299,95' -> 1299.95.
    Dynamicweb (juuls.dk) har skiftet til punktum-decimal ('229.00'), så
    et punktum med præcis 2 efterfølgende cifre tolkes som decimaltegn.
    Returnerer None ved ingen tal."""
    if text is None:
        return None
    raw = re.sub(r"[^\d,\.]", "", str(text))
    if not raw or not re.search(r"\d", raw):
        return None
    if "," in raw:
        raw = raw.replace(".", "").replace(",", ".")
    else:
        parts = raw.split(".")
        if len(parts) == 2 and len(parts[1]) <= 2:
            pass  # decimal-punktum (fx '229.00', '219.0'), behold
        else:
            raw = raw.replace(".", "")  # tusindtalsseparator (fx '1.299')
    try:
        return float(raw)
    except ValueError:
        return None


def to_volume_cl(text: str | None) -> float | None:
    """Parse volumen fra tekst til cl. '70cl', '70 cl', '0,7 L', '1 liter'."""
    if not text:
        return None
    t = str(text).lower().replace(",", ".")
    m = re.search(r"(\d+(?:\.\d+)?)\s*(cl|centiliter)\b", t)
    if m:
        return float(m.group(1))
    m = re.search(r"(\d+(?:\.\d+)?)\s*(l|liter|ltr)\b", t)
    if m:
        return round(float(m.group(1)) * 100, 1)
    m = re.search(r"(\d+(?:\.\d+)?)\s*ml\b", t)
    if m:
        return round(float(m.group(1)) / 10, 1)
    return None


def to_volume_from_product_text(text: str | None) -> float | None:
    """Find flaskens volumen uden at bruge mængder fra cocktailopskrifter."""
    if not text:
        return None
    value = str(text)
    patterns = (
        # Explicit specifikation: 'Volumen: 70 cl' / 'Størrelse : 70cl'.
        r"\b(?:volumen|størrelse|indhold)\b\s*:?\s*(\d+(?:[.,]\d+)?)\s*(cl|ml|l|liter)\b",
        # Rombo-afslutning: '40% - 70 cl' / '45,1% vol. – 70cl'.
        r"%\s*(?:vol\.?\s*)?[-–]\s*(\d+(?:[.,]\d+)?)\s*(cl|ml|l|liter)\b",
    )
    for pattern in patterns:
        match = re.search(pattern, value, re.I)
        if match:
            return to_volume_cl(f"{match.group(1)} {match.group(2)}")
    return None


def to_ean(value: str | None) -> str | None:
    """Rens EAN/GTIN til ren cifferstreng (EAN-8/13, GTIN-14).
    Returnerer None hvis resultatet ikke er 8-14 cifre — interne shop-SKU'er
    og andet skralt skal ikke ende i products.ean (CHECK-vagt i DB'en)."""
    if value is None:
        return None
    digits = re.sub(r"\D", "", str(value))
    if not (8 <= len(digits) <= 14):
        return None
    return digits


def to_abv(text: str | None) -> float | None:
    """Parse ABV: '40% vol', '40%', '40.0'."""
    if not text:
        return None
    m = re.search(r"(\d+(?:[.,]\d+)?)\s*%", str(text))
    if not m:
        return None
    return float(m.group(1).replace(",", "."))


def to_abv_from_product_text(text: str | None) -> float | None:
    """Find ABV i produkttekst uden at forveksle den med andre procenter.

    Explicit ABV-mærkning og procent koblet til flaskestørrelse prioriteres.
    Returnerer None når teksten kun indeholder fx '100% melasse' eller
    '96% genbrugsglas'. Den enkle to_abv() bruges som fallback på produktnavnet.
    """
    if not text:
        return None
    value = str(text)
    patterns = (
        # Spitus: 'Alkohol %: 40,0' og 'Alkohol % : 43,0'.
        r"\b(?:alkoholprocent|alkohol|abv)\b\s*%\s*[:=]?\s*(\d+(?:[.,]\d+)?)",
        # Produktspecifikationer: 'Alkoholprocent 47%' / 'ABV: 40%'.
        r"\b(?:alkoholprocent|alkohol|abv)\b\s*[:=]?\s*(\d+(?:[.,]\d+)?)\s*%",
        # Shopify-tags og brødtekst: '47% ABV', '40% vol', '48% alkohol'.
        r"(\d+(?:[.,]\d+)?)\s*%\s*(?:vol\.?|abv|alkohol)\b",
        # Rombo-afslutning: '45,1% vol. - 70 cl' / '40% – 70cl'.
        r"(\d+(?:[.,]\d+)?)\s*%\s*(?:vol\.?\s*)?[-–]\s*\d+(?:[.,]\d+)?\s*(?:cl|ml|l|liter)\b",
    )
    for pattern in patterns:
        match = re.search(pattern, value, re.I)
        if match:
            return float(match.group(1).replace(",", "."))
    return None


def parse_product_specs(html_text: str | None) -> dict[str, float | None]:
    """Udtræk volumen og ABV fra synlige produktspecifikationer i HTML."""
    empty = {"volume_cl": None, "abv": None}
    if not html_text:
        return empty
    text = re.sub(
        r"<(script|style)\b[^>]*>.*?</\1\s*>", " ", html_text,
        flags=re.I | re.S,
    )
    text = htmllib.unescape(re.sub(r"<[^>]+>", " ", text))
    text = re.sub(r"\s+", " ", text).strip()
    volume = re.search(
        r"\bVolumen\b\s*:?\s*(\d+(?:[.,]\d+)?)\s*(cl|ml|l|liter)\b",
        text,
        re.I,
    )
    abv = re.search(
        r"\b(?:Alkoholprocent|Alkohol|ABV)\b\s*:?\s*(\d+(?:[.,]\d+)?)\s*%",
        text,
        re.I,
    )
    return {
        "volume_cl": (
            to_volume_cl(f"{volume.group(1)} {volume.group(2)}") if volume else None
        ),
        "abv": float(abv.group(1).replace(",", ".")) if abv else None,
    }


# Volumen-særltilfælde fra Juuls (aftalt i vidensbasen)
def juuls_volume_fix(name: str, volume_cl: float | None) -> float | None:
    n = (name or "").lower()
    if "eco pouch" in n:
        return 280.0
    if "magnum" in n:
        return 150.0
    if "bib" in n or "bag in box" in n:
        return 300.0
    return volume_cl


ROW_COLUMNS = (
    "name, url, price_dkk, in_stock, volume_cl, abv, image_url, description, ean, scraped_at"
)


def normalize_name_py(name: str | None) -> str:
    """Simpel normalisering svarende til DB'ens normalize_name: lowercase,
    ikke-alfanumeriske tegn -> mellemrum, kollaps whitespace."""
    return re.sub(r"[^a-z0-9æøå]+", " ", (name or "").lower()).strip()


def dedupe_rows(rows: list[dict]) -> list[dict]:
    """Fjern dubletter af SAMME produkt — key er (normaliseret navn, volumen),
    IKKE url: butikker laver ofte URL-varianter af samme produkt
    (fx '-1'-suffiks hos Juuls). Beholder første forekomst."""
    seen = set()
    out = []
    for r in rows:
        if not r.get("name") or not r.get("url"):
            continue
        key = (normalize_name_py(r.get("name")), r.get("volume_cl"))
        if key in seen:
            continue
        seen.add(key)
        out.append(r)
    return out


def write_import_sql(
    shop_label: str,
    staging_table: str,
    shop_url: str,
    rows: list[dict],
    out_path: str,
    extra_notes: str = "",
) -> str:
    """Skriver færdig import-SQL: CREATE IF NOT EXISTS, TRUNCATE, INSERTs,
    import_shop-kald og kontrolquery. Returnerer sti + kontrolinfo."""
    # 2026-12-12: multi-flaske-filter for ALLE butikker (centraliseret her,
    # så gamle scrapere som spitus/whiskydk/rombo også er dækket).
    # 2026-12-19: in-place-filtrering — ellers viser callerens sanity-print
    # stadig de ekskluderede rækker (Bergs "53 rækker" med Rum Cream i quizzen
    # selvom filen var korrekt). Filteret SKAL synliggøres i sanity-output.
    filtered = filter_multi_bottle(rows)
    rows[:] = filtered
    now = datetime.now().strftime("%Y-%m-%d")
    ts = f"{now}"
    lines = []
    lines.append(f"-- {shop_label} import (staging) - {len(rows)} rom")
    lines.append(f"-- Genereret af scripts/scrape/ - scraped_at {ts}")
    lines.append(f"-- Koer: 1) hele denne fil, 2) SELECT * FROM import_shop('{shop_label}', '{shop_url}', '{staging_table}', 'Rom');")
    if extra_notes:
        lines.append(f"-- {extra_notes}")
    lines.append("")
    lines.append(f"""CREATE TABLE IF NOT EXISTS {staging_table} (
    name TEXT,
    url TEXT,
    price_dkk NUMERIC,
    in_stock BOOLEAN NOT NULL,
    volume_cl NUMERIC,
    abv NUMERIC,
    image_url TEXT,
    description TEXT,
    ean TEXT,
    scraped_at TIMESTAMPTZ NOT NULL
);""")
    # 2026-12-29: ean-kolonne. Gamle staging-tabeller får den via migrationen
    # (DO-loop over stg_%); her sikrer vi at selvlapsende tabeller også har den.
    lines.append(f"ALTER TABLE {staging_table} ADD COLUMN IF NOT EXISTS ean TEXT;")
    lines.append("")
    lines.append("-- Standard: tøm staging før hver gen-import, så gamle rækker aldrig blandes med nye.")
    lines.append(f"TRUNCATE {staging_table};")
    lines.append(f"ALTER TABLE {staging_table} ENABLE ROW LEVEL SECURITY;")
    lines.append("")
    for r in rows:
        vals = [
            sql_str(r.get("name")),
            sql_str(r.get("url")),
            str(r.get("price_dkk")) if r.get("price_dkk") is not None else "NULL",
            "TRUE" if r.get("in_stock") else "FALSE",
            str(r.get("volume_cl")) if r.get("volume_cl") is not None else "NULL",
            str(r.get("abv")) if r.get("abv") is not None else "NULL",
            sql_str(r.get("image_url")),
            sql_str(clean_description(r.get("description"))),
            sql_str(r.get("ean")),
            f"TIMESTAMPTZ '{ts} 12:00:00+00'",
        ]
        lines.append(f"INSERT INTO {staging_table} ({ROW_COLUMNS}) VALUES ({', '.join(vals)});")
    lines.append("")
    lines.append(f"SELECT * FROM import_shop('{shop_label}', '{shop_url}', '{staging_table}', 'Rom');")
    lines.append("")
    lines.append(f"""-- Kontrolquery (kør efter import):
SELECT
  COUNT(*) AS total,
  COUNT(*) FILTER (WHERE in_stock) AS paa_lager,
  COUNT(*) FILTER (WHERE NOT in_stock) AS udsolgt,
  COUNT(*) FILTER (WHERE volume_cl IS NULL) AS uden_volumen,
  COUNT(*) FILTER (WHERE abv IS NULL) AS uden_abv,
  COUNT(*) FILTER (WHERE ean IS NOT NULL) AS med_ean,
  MIN(price_dkk) AS min_pris,
  MAX(price_dkk) AS max_pris
FROM {staging_table};""")
    lines.append("")
    content = "\n".join(lines)
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(content)
    # Verifikation: ingen NUL-bytes, alle INSERT-linjer afslutter med ');'
    assert "\x00" not in content, "NUL-byte i output!"
    bad = [l for l in lines if l.startswith("INSERT INTO") and not l.rstrip().endswith(");")]
    assert not bad, f"Ugyldige INSERT-linjer: {bad[:3]}"
    return out_path
