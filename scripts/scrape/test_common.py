"""Deterministiske enhedstests for scripts/scrape/common.py.

Køres uden eksterne pakker og uden netværkskald:
    python3.11 scripts/scrape/test_common.py
"""

from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import sys
import tempfile
import unittest
from unittest import mock

# Gør testen kørbar både direkte og via unittest discovery fra repo-roden.
SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import common  # noqa: E402


class ToFloatTests(unittest.TestCase):
    def test_danske_og_dynamicweb_talformater(self):
        cases = {
            "329,95": 329.95,
            "1.299,95 kr.": 1299.95,
            "1.299": 1299.0,
            "1.299,-": 1299.0,
            "229.00": 229.0,
            "219.5": 219.5,
        }
        for text, expected in cases.items():
            with self.subTest(text=text):
                self.assertEqual(common.to_float(text), expected)

    def test_ugyldigt_eller_tomt_input_giver_none(self):
        for value in (None, "", "Udsolgt", "kr."):
            with self.subTest(value=value):
                self.assertIsNone(common.to_float(value))


class CoerceStockTests(unittest.TestCase):
    def test_negative_og_ukendte_statuser_giver_altid_false(self):
        for value in (
            "Ikke på lager",
            "Udsolgt",
            "Forudbestil",
            "Out of stock",
            None,
            "",
            "Ukendt tilgængelighed",
            False,
        ):
            with self.subTest(value=value):
                self.assertIs(common.coerce_stock(value), False)

    def test_positive_statuser_giver_true(self):
        for value in ("På lager", "Kun 2 på lager", "Få på lager", True):
            with self.subTest(value=value):
                self.assertIs(common.coerce_stock(value), True)

    def test_ikke_på_lager_rammes_ikke_af_positivt_match(self):
        self.assertIs(common.coerce_stock("Ikke på lager"), False)


class MultiBottleFilterTests(unittest.TestCase):
    def test_udeukkede_produkter_og_emner(self):
        names = (
            "24 Days of Rum Julekalender",
            "Rom Smagekasse",
            "Gavekort 500 kr.",
            "Alkoholfri Rom",
            "Rum Cream Liqueur",
            "Romkugler",
            "Torabhaig 12 år",
            "Smag, lyt: Romfestival",
            "Don Papa 6x10cl",
            "Planteray 24 stk x 2cl",
            "Rum Box 3 x 20 ml",
            "Mojito opskrift med Bacardi Carta Blanca",
            "To gode kammerater blogindlæg af Jan Ohrt",
            "Caroni – 100% Trinidad Rum - Bogen om det ikoniske Destilleri",
            "Abuelo 12YO + Abuelo Two Oaks 20 cl",
        )
        for name in names:
            with self.subTest(name=name):
                self.assertIsNotNone(common.EXCLUDE_NAME.search(name))

    def test_enkeltflasker_og_gaveæsker_med_glas_beholdes(self):
        names = (
            "Havana Club 7 Year Old 70 cl",
            "Don Papa Baroko inkl. 2 glas",
            "Planteray XO Gaveæske",
        )
        for name in names:
            with self.subTest(name=name):
                self.assertIsNone(common.EXCLUDE_NAME.search(name))

    def test_filter_returnerer_kun_de_tilladte_rækker(self):
        rows = [
            {"name": "Don Papa Baroko inkl. 2 glas"},
            {"name": "Rom Julekalender"},
            {"name": "Planteray XO Gaveæske"},
            {"name": "Rum Box 6x10cl"},
        ]
        with redirect_stdout(StringIO()):
            kept = common.filter_multi_bottle(rows)
        self.assertEqual(
            [row["name"] for row in kept],
            ["Don Papa Baroko inkl. 2 glas", "Planteray XO Gaveæske"],
        )

    def test_miniatureprøver_på_højst_10_cl_ekskluderes(self):
        rows = [
            {"name": "Bacardi Superior Carta Blanca 5cl", "volume_cl": 5.0},
            {"name": "Romprøve 10 cl", "volume_cl": 10.0},
            {"name": "Abuelo miniature 20 cl", "volume_cl": 20.0},
            {"name": "Havana Club 7 70 cl", "volume_cl": 70.0},
            {"name": "Ukendt volumen", "volume_cl": None},
        ]
        with redirect_stdout(StringIO()):
            kept = common.filter_multi_bottle(rows)
        self.assertEqual(
            [row["name"] for row in kept],
            ["Abuelo miniature 20 cl", "Havana Club 7 70 cl", "Ukendt volumen"],
        )


class VolumeTests(unittest.TestCase):
    def test_volumen_konverteres_til_centiliter(self):
        cases = {
            "70cl": 70.0,
            "70 cl": 70.0,
            "0,7 L": 70.0,
            "0.7 liter": 70.0,
            "700 ml": 70.0,
            "1 liter": 100.0,
        }
        for text, expected in cases.items():
            with self.subTest(text=text):
                self.assertEqual(common.to_volume_cl(text), expected)

    def test_manglende_volumen_giver_none(self):
        for value in (None, "", "Ukendt"):
            with self.subTest(value=value):
                self.assertIsNone(common.to_volume_cl(value))

    def test_volumen_fra_produkttekst_bruger_flasken_ikke_opskriften(self):
        cases = (
            ("Prøv en Stormy: 4 cl Black Barrel 8 cl ginger beer. 40% - 70 cl.", 70.0),
            ("Størrelse : 70cl Alkohol % : 43,0", 70.0),
            ("Volumen: 700 ml", 70.0),
            ("45,1% vol. – 1 liter", 100.0),
        )
        for text, expected in cases:
            with self.subTest(text=text):
                self.assertEqual(common.to_volume_from_product_text(text), expected)

    def test_volumen_fra_produkttekst_ignorerer_egen_opskrift(self):
        self.assertIsNone(
            common.to_volume_from_product_text("4 cl Black Barrel 8 cl ginger beer")
        )

    def test_juuls_særtilfælde(self):
        cases = (
            ("Eco Pouch", None, 280.0),
            ("Magnum", 70.0, 150.0),
            ("BIB", None, 300.0),
            ("Bag in Box", None, 300.0),
            ("Almindelig rom", 70.0, 70.0),
            ("Almindelig rom", None, None),
        )
        for name, volume, expected in cases:
            with self.subTest(name=name, volume=volume):
                self.assertEqual(common.juuls_volume_fix(name, volume), expected)


class EanAndAbvTests(unittest.TestCase):
    def test_gyldige_ean_længder_beholdes(self):
        for value in ("12345678", "5701234567894", "12345678901234"):
            with self.subTest(value=value):
                self.assertEqual(common.to_ean(value), value)

    def test_interne_sku_og_ugyldige_ean_giver_none(self):
        for value in (None, "1234567", "123456789012345", "ABC"):
            with self.subTest(value=value):
                self.assertIsNone(common.to_ean(value))

    def test_ean_renses_for_formatering(self):
        self.assertEqual(common.to_ean("EAN: 5701234567894"), "5701234567894")

    def test_abv_med_procenttegn_parses(self):
        cases = {"40% vol": 40.0, "40,5 %": 40.5, "57.2%": 57.2}
        for text, expected in cases.items():
            with self.subTest(text=text):
                self.assertEqual(common.to_abv(text), expected)

    def test_abv_uden_procenttegn_giver_none(self):
        for value in (None, "", "40", "40 vol"):
            with self.subTest(value=value):
                self.assertIsNone(common.to_abv(value))

    def test_abv_fra_produkttekst_prioriterer_den_reelle_alkoholprocent(self):
        cases = (
            ("100% kobber pot stills. Alkoholprocent 47%", 47.0),
            ("100% vedvarende energi. Alkohol %: 40,0 Størrelse: 70 cl", 40.0),
            ("100% melasse. 57,1% - 70 cl.", 57.1),
            ("14 years aged 47% ABV", 47.0),
            ("5% Angel’s share. 45,1% vol. - 70 cl.", 45.1),
            ("100% naturlig. 40% – 70cl.", 40.0),
            ("Størrelse : 70cl Alkohol % : 43,0", 43.0),
        )
        for text, expected in cases:
            with self.subTest(text=text):
                self.assertEqual(common.to_abv_from_product_text(text), expected)

    def test_abv_fra_produkttekst_ignorerer_andre_procenter(self):
        for value in (
            None,
            "",
            "100% kobber pot stills",
            "96 % genbrugsglas",
            "5% af rommen går tabt",
        ):
            with self.subTest(value=value):
                self.assertIsNone(common.to_abv_from_product_text(value))


class ProductSpecTests(unittest.TestCase):
    def test_specifikationer_parses_uden_script_støj(self):
        html = """
        <script>var fake = 'Volumen 999 cl Alkoholprocent 99%';</script>
        <div><span>Volumen</span><span>70 cl.</span></div>
        <div><span>Alkoholprocent</span><span>47%</span></div>
        """
        self.assertEqual(
            common.parse_product_specs(html),
            {"volume_cl": 70.0, "abv": 47.0},
        )

    def test_specifikationer_håndterer_ml_og_komma(self):
        html = "<dt>Volumen</dt><dd>700 ml</dd><dt>ABV</dt><dd>57,1 %</dd>"
        self.assertEqual(
            common.parse_product_specs(html),
            {"volume_cl": 70.0, "abv": 57.1},
        )

    def test_manglende_specifikationer_giver_none(self):
        self.assertEqual(
            common.parse_product_specs("<html><body>Ingen specifikationer</body></html>"),
            {"volume_cl": None, "abv": None},
        )


class UrlDescriptionAndSqlTests(unittest.TestCase):
    def test_opskrifts_og_cocktail_url_afvises(self):
        self.assertTrue(common.is_product_url("https://shop.dk/produkt/rom"))
        self.assertFalse(common.is_product_url("https://shop.dk/opskrift/mojito"))
        self.assertFalse(common.is_product_url("https://shop.dk/COCKTAIL/daiquiri"))

    def test_beskrivelse_renses_uden_sammenlimede_ord(self):
        self.assertEqual(
            common.clean_description("  Første linje\r\nAnden   linje\nTredje  "),
            "Første linje Anden linje Tredje",
        )
        for value in (None, "", "   "):
            with self.subTest(value=value):
                self.assertIsNone(common.clean_description(value))

    def test_sql_str_escaper_apostroffer_og_fjerner_nul_bytes(self):
        self.assertEqual(common.sql_str(None), "NULL")
        self.assertEqual(common.sql_str("Don Papa's"), "'Don Papa''s'")
        self.assertEqual(common.sql_str("A\x00B"), "'AB'")


class NormalizeAndDedupeTests(unittest.TestCase):
    def test_normalize_name_py(self):
        self.assertEqual(common.normalize_name_py("  Don   Papa's 12 ÅR! "), "don papa s 12 år")
        self.assertEqual(common.normalize_name_py("Rom & Rum"), "rom rum")
        self.assertEqual(common.normalize_name_py(None), "")

    def test_dedupe_bruger_normaliseret_navn_og_volumen_ikke_url(self):
        first = {"name": "Havana Club 7 år", "url": "https://shop.dk/rom", "volume_cl": 70}
        duplicate = {"name": "havana club 7 år", "url": "https://shop.dk/rom-1", "volume_cl": 70}
        other_volume = {"name": "Havana Club 7 år", "url": "https://shop.dk/rom-35cl", "volume_cl": 35}
        result = common.dedupe_rows([first, duplicate, other_volume])
        self.assertEqual(result, [first, other_volume])

    def test_rækker_uden_navn_eller_url_springes_over(self):
        valid = {"name": "Rom", "url": "https://shop.dk/rom", "volume_cl": 70}
        rows = [
            {"name": "", "url": "https://shop.dk/tom", "volume_cl": 70},
            {"name": "Mangler URL", "url": "", "volume_cl": 70},
            valid,
        ]
        self.assertEqual(common.dedupe_rows(rows), [valid])


class WriteImportSqlTests(unittest.TestCase):
    def test_sql_filen_er_gyldig_og_rækkerne_filteres_in_place(self):
        rows = [
            {
                "name": "Don Papa's Baroko",
                "url": "https://example.dk/product",
                "price_dkk": 329.95,
                "in_stock": True,
                "volume_cl": 70,
                "abv": 40,
                "image_url": "https://example.dk/image.jpg",
                "description": "Første\x00\r\nAnden",
                "ean": "5701234567894",
            },
            {
                "name": "Rom Julekalender",
                "url": "https://example.dk/calendar",
                "price_dkk": 499,
                "in_stock": True,
                "volume_cl": None,
                "abv": None,
                "image_url": None,
                "description": None,
                "ean": None,
            },
        ]

        with tempfile.TemporaryDirectory() as temp_dir:
            out_path = str(Path(temp_dir) / "test_import.sql")
            with mock.patch.object(common, "datetime") as datetime_mock:
                datetime_mock.now.return_value.strftime.return_value = "2026-12-30"
                with redirect_stdout(StringIO()):
                    result = common.write_import_sql(
                        shop_label="Test Shop",
                        staging_table="stg_test",
                        shop_url="https://example.dk",
                        rows=rows,
                        out_path=out_path,
                        extra_notes="Testnote",
                    )

            self.assertEqual(result, out_path)
            content = Path(out_path).read_text(encoding="utf-8")

        # write_import_sql skal synliggøre filtreringen for callerens sanity-print.
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["name"], "Don Papa's Baroko")

        self.assertIn("-- Test Shop import (staging) - 1 rom", content)
        self.assertIn("CREATE TABLE IF NOT EXISTS stg_test", content)
        self.assertIn("ALTER TABLE stg_test ENABLE ROW LEVEL SECURITY;", content)
        self.assertIn("TRUNCATE stg_test;", content)
        self.assertIn("'Don Papa''s Baroko'", content)
        self.assertIn("'Første Anden'", content)
        self.assertIn("TIMESTAMPTZ '2026-12-30 12:00:00+00'", content)
        self.assertIn(
            "SELECT * FROM import_shop('Test Shop', 'https://example.dk', 'stg_test', 'Rom');",
            content,
        )
        self.assertNotIn("\x00", content)
        self.assertNotIn("Rom Julekalender", content)

        lines = content.splitlines()
        insert_lines = [line for line in lines if line.startswith("INSERT INTO")]
        self.assertEqual(len(insert_lines), 1)
        for line in insert_lines:
            self.assertTrue(line.rstrip().endswith(");"))
        self.assertLess(
            lines.index("TRUNCATE stg_test;"),
            next(i for i, line in enumerate(lines) if line.startswith("INSERT INTO")),
        )


if __name__ == "__main__":
    unittest.main()
