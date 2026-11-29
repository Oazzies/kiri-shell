"""Unit tests for scripts/gen-themes: tokens and icons are read as Tokens.qml and IconData.js
write them, the design's roles land in the right KDE, GTK and Ghostty slots, icons keep
their knockout, and a missing token fails with its name. Run by scripts/check."""

import configparser
import re
import importlib.machinery
import importlib.util
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
_loader = importlib.machinery.SourceFileLoader("gen_themes", str(REPO_ROOT / "scripts/gen-themes"))
_spec = importlib.util.spec_from_loader("gen_themes", _loader)
gen = importlib.util.module_from_spec(_spec)
_loader.exec_module(gen)

SVG = "{http://www.w3.org/2000/svg}"


def real_tokens():
    return gen.parse_tokens((REPO_ROOT / "src/theme/Tokens.qml").read_text(encoding="utf-8"))


def kde(tokens):
    parser = configparser.ConfigParser(interpolation=None, strict=True)
    parser.optionxform = str
    parser.read_string(gen.kde_scheme(tokens))
    return parser


class ParseTokens(unittest.TestCase):
    def test_kinds(self):
        tokens = gen.parse_tokens(
            '    readonly property color ink: "#3B3934"\n'
            "    readonly property int size: 12\n"
            "    readonly property real amount: 0.5\n"
            '    readonly property string font: "Noto Sans"\n'
            '    readonly property list<color> pair: ["#000000", "#FFFFFF"]\n'
            "    readonly property list<real> box: [7, 9, 26.5, -2]\n"
            "    readonly property list<real> bad: [root.size]\n"
            "    readonly property color line: root.ink\n"
            "    readonly property color clear: Qt.rgba(root.ink.r, 0, 0, 0)\n"
        )
        self.assertEqual(tokens["ink"], "#3b3934")
        self.assertEqual(tokens["size"], 12)
        self.assertEqual(tokens["amount"], 0.5)
        self.assertEqual(tokens["font"], "Noto Sans")
        self.assertEqual(tokens["pair"], ["#000000", "#ffffff"])
        self.assertEqual(tokens["box"], [7.0, 9.0, 26.5, -2.0])
        self.assertNotIn("bad", tokens)
        self.assertEqual(tokens["line"], "#3b3934")
        self.assertNotIn("clear", tokens)

    def test_theme_values(self):
        text = (
            '    readonly property color inkKiri: "#3B3934"\n'
            '    readonly property color inkDusk: "#D9D3C1"\n'
            "    readonly property color ink: root.dusk ? root.inkDusk : root.inkKiri\n"
            "    readonly property color line: root.ink\n"
        )
        self.assertEqual(gen.parse_tokens(text)["ink"], "#3b3934")
        dusk = gen.parse_tokens(text, "Dusk")
        self.assertEqual(dusk["ink"], "#d9d3c1")
        self.assertEqual(dusk["line"], "#d9d3c1", "an alias follows the theme")
        with self.assertRaises(gen.GenError):
            gen.parse_tokens(text, "Neon")

    def test_every_kiri_colour_has_a_dusk_twin_and_switches(self):
        text = (REPO_ROOT / "src/theme/Tokens.qml").read_text(encoding="utf-8")
        kiri = re.findall(r"readonly property (?:color|list<color>) (\w+)Kiri: ", text)
        self.assertGreater(len(kiri), 10)
        for name in kiri:
            self.assertIn(f" {name}Dusk: ", text, f"{name} has no Dusk value")
            self.assertIn(f" {name}: root.dusk ? root.{name}Dusk : root.{name}Kiri\n", text, f"{name} doesn't switch")
        light, dark = real_tokens(), gen.parse_tokens(text, "Dusk")
        self.assertNotEqual(light["panel"], dark["panel"])
        self.assertEqual(light["sunRed"], dark["sunRed"], "the sun stays red in both")

    def test_dusk_variant(self):
        text = (REPO_ROOT / "src/theme/Tokens.qml").read_text(encoding="utf-8")
        dusk = gen.parse_tokens(text, "Dusk")
        parser = configparser.ConfigParser(interpolation=None, strict=True)
        parser.optionxform = str
        parser.read_string(gen.kde_scheme(dusk, gen.DUSK))
        self.assertEqual(parser["General"]["Name"], "KiriDusk")
        self.assertEqual(parser["Colors:View"]["BackgroundNormal"], gen.rgb(dusk["popup"]))
        self.assertIn("adw-gtk3-dark/gtk-3.0/gtk.css", gen.gtk_css(dusk, "3", gen.DUSK))
        self.assertIn("Inherits=breeze-dark,hicolor", gen.icon_index(["places"], gen.DUSK).splitlines())
        self.assertIn(f"background = {dusk['terminalBackground']}", gen.ghostty_theme(dusk, gen.DUSK).splitlines())

    def test_render_writes_both_variants(self):
        text = (REPO_ROOT / "src/theme/Tokens.qml").read_text(encoding="utf-8")
        icons = gen.parse_icons((REPO_ROOT / "src/theme/IconData.js").read_text(encoding="utf-8"))
        with tempfile.TemporaryDirectory() as d:
            out = Path(d)
            gen.render(out, text, icons)
            for name in ("Kiri", "KiriDusk"):
                for f in (f"data/color-schemes/{name}.colors", f"data/icons/{name}/index.theme",
                          f"data/themes/{name}/gtk-3.0/gtk.css", f"data/themes/{name}/gtk-4.0/gtk.css",
                          f"config/ghostty/themes/{name}"):
                    self.assertTrue((out / f).is_file(), f)
            self.assertTrue((out / "session/environment").is_file())

    def test_nothing_found_fails(self):
        with self.assertRaises(gen.GenError):
            gen.parse_tokens("Item {}")

    def test_real_tokens_have_what_the_themes_need(self):
        tokens = real_tokens()
        for name in ["ink", "popup", "panel", "text", "inkSoft", "border", "borderStrong", "dangerText",
                     "dangerFill", "onDanger", "appSelection", "terminalBackground", "fontMono"]:
            self.assertIn(name, tokens)
        self.assertEqual(len(tokens["terminalNormal"]), 8)
        self.assertEqual(len(tokens["terminalBright"]), 8)


class Icons(unittest.TestCase):
    def test_every_mapped_icon_exists(self):
        icons = gen.parse_icons((REPO_ROOT / "src/theme/IconData.js").read_text(encoding="utf-8"))
        for icon in gen.ICON_FILES:
            self.assertIn(icon, icons)

    def test_names_are_unique(self):
        names = [n for _, ns in gen.ICON_FILES.values() for n in ns]
        self.assertEqual(len(names), len(set(names)))

    def test_no_name_that_settings_pages_fall_back_to(self):
        names = [n for _, ns in gen.ICON_FILES.values() for n in ns]
        self.assertNotIn("preferences-system", names)
        for generic in ["text-x-generic", "image-x-generic", "package-x-generic"]:
            self.assertNotIn(generic, names)

    def test_knockout(self):
        svg = gen.icon_svg('<circle cx="20" cy="20" r="18" fill="@fg@"/><path d="M1 1h2" stroke="@cut@"/>',
                           40, 40, "#3b3934")
        root = ET.fromstring(svg)
        mask = root.find(f"{SVG}mask")
        self.assertEqual(mask.find(f"{SVG}circle").get("fill"), "#fff")
        self.assertEqual(mask.find(f"{SVG}path").get("stroke"), "#000")
        rect = root.find(f"{SVG}rect")
        self.assertEqual(rect.get("fill"), "#3b3934")
        self.assertEqual(rect.get("mask"), "url(#glyph)")
        self.assertEqual(root.get("viewBox"), "0 0 40 40")

    def test_unknown_slot_fails(self):
        with self.assertRaises(gen.GenError):
            gen.icon_svg('<circle fill="@other@"/>', 40, 40, "#000000")

    def test_index_theme(self):
        parser = configparser.ConfigParser(interpolation=None)
        parser.optionxform = str
        parser.read_string(gen.icon_index(["apps", "places"]))
        self.assertEqual(parser["Icon Theme"]["Inherits"], "breeze,hicolor")
        self.assertEqual(parser["Icon Theme"]["Directories"], "scalable/apps,scalable/places")
        self.assertEqual(parser["scalable/places"]["Type"], "Scalable")
        self.assertEqual(parser["scalable/places"]["Context"], "Places")
        self.assertEqual(parser["scalable/apps"]["MinSize"], "24")


class KdeScheme(unittest.TestCase):
    def setUp(self):
        self.tokens = real_tokens()
        self.scheme = kde(self.tokens)

    def colour(self, name):
        return gen.rgb(self.tokens[name])

    def test_roles(self):
        s = self.scheme
        self.assertEqual(s["Colors:Window"]["BackgroundNormal"], self.colour("panel"))
        self.assertEqual(s["Colors:View"]["BackgroundNormal"], self.colour("popup"))
        self.assertEqual(s["Colors:View"]["ForegroundNormal"], self.colour("text"))
        self.assertEqual(s["Colors:Selection"]["BackgroundNormal"], self.colour("ink"))
        self.assertEqual(s["Colors:Selection"]["ForegroundNormal"], self.colour("popup"))
        self.assertEqual(s["Colors:Tooltip"]["BackgroundNormal"], self.colour("ink"))
        self.assertEqual(s["Colors:View"]["ForegroundNegative"], self.colour("dangerText"))
        self.assertEqual(s["General"]["ColorScheme"], "Kiri")

    def test_every_set_is_complete(self):
        keys = {"BackgroundAlternate", "BackgroundNormal", "DecorationFocus", "DecorationHover", "ForegroundActive",
                "ForegroundInactive", "ForegroundLink", "ForegroundNegative", "ForegroundNeutral", "ForegroundNormal",
                "ForegroundPositive", "ForegroundVisited"}
        for name in ["Button", "Complementary", "Header", "Header][Inactive", "Selection", "Tooltip", "View", "Window"]:
            self.assertEqual(set(self.scheme[f"Colors:{name}"].keys()), keys, name)

    def test_red_only_for_warnings(self):
        red = gen.rgb(self.tokens["sunRed"])
        for section in self.scheme.sections():
            for key, value in self.scheme[section].items():
                self.assertNotEqual(value, red, f"{section}/{key}")

    def test_rgb(self):
        self.assertEqual(gen.rgb("#3B3934"), "59,57,52")
        with self.assertRaises(gen.GenError):
            gen.rgb("#123")

    def test_missing_token_is_named(self):
        tokens = dict(self.tokens)
        del tokens["panel"]
        with self.assertRaisesRegex(gen.GenError, "'panel'"):
            gen.kde_scheme(tokens)


class Gtk(unittest.TestCase):
    def test_imports_adw_gtk3_then_recolours(self):
        tokens = real_tokens()
        for version in ("3", "4"):
            css = gen.gtk_css(tokens, version)
            lines = [line for line in css.splitlines() if line and not line.startswith("/*")]
            self.assertEqual(lines[0], f'@import url("file:///usr/share/themes/adw-gtk3/gtk-{version}.0/gtk.css");')
            self.assertIn(f"@define-color window_bg_color {tokens['popup']};", lines)
            self.assertIn(f"@define-color accent_bg_color {tokens['ink']};", lines)
            self.assertIn(f"@define-color headerbar_bg_color {tokens['panel']};", lines)
        self.assertIn(":root { --accent-bg-color: @accent_bg_color; }", gen.gtk_css(tokens, "4").splitlines())
        self.assertNotIn("--accent-bg-color", gen.gtk_css(tokens, "3"))

    def test_names_are_unique(self):
        names = [name for name, _ in gen.gtk_colours(real_tokens())]
        self.assertEqual(len(names), len(set(names)))


class Ghostty(unittest.TestCase):
    def test_palette(self):
        tokens = real_tokens()
        lines = gen.ghostty_theme(tokens).splitlines()
        self.assertIn(f"palette = 0={tokens['terminalNormal'][0]}", lines)
        self.assertIn(f"palette = 15={tokens['terminalBright'][7]}", lines)
        self.assertIn(f"background = {tokens['terminalBackground']}", lines)
        self.assertIn(f"selection-background = {tokens['terminalSelection']}", lines)
        self.assertFalse(any(line.startswith("font-") for line in lines))

    def test_short_palette_fails(self):
        tokens = dict(real_tokens(), terminalBright=["#000000"])
        with self.assertRaises(gen.GenError):
            gen.ghostty_theme(tokens)


class Session(unittest.TestCase):
    def test_environment(self):
        lines = gen.session_environment(real_tokens()).splitlines()
        self.assertIn("QT_QPA_PLATFORMTHEME=kde", lines)
        self.assertIn("XCURSOR_THEME=breeze_cursors", lines)
        self.assertIn("XCURSOR_SIZE=24", lines)


class Render(unittest.TestCase):
    def test_refuses_a_folder_it_did_not_make(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(gen.main([d]), 1)

    def test_writes_every_part(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "out"
            self.assertEqual(gen.main([str(out)]), 0)
            self.assertTrue((out / "data/color-schemes/Kiri.colors").is_file())
            self.assertFalse((out / "data/icons/Kiri/scalable/apps").exists(), "no app icons since Phase 9")
            self.assertTrue((out / "data/icons/Kiri/scalable/places/folder-download.svg").is_file())
            self.assertTrue((out / "data/themes/Kiri/gtk-3.0/gtk.css").is_file())
            self.assertTrue((out / "config/ghostty/themes/Kiri").is_file())
            # A second run replaces its own output.
            self.assertEqual(gen.main([str(out)]), 0)


if __name__ == "__main__":
    unittest.main()
