"""Unit tests for scripts/kiri-icons: a logo on a plate and one in light and dark parts are
cut out of ink, a rim along the outline isn't, noise and unreadable files get the app's
initials in the container for its kind, lookup prefers a scalable icon, results are cached,
and bad requests are answered, not fatal. Icons are drawn here as SVG; rendering needs
rsvg-convert, which the shell needs too: without it these fail rather than skip. Run by
scripts/check."""

import contextlib
import importlib.machinery
import importlib.util
import io
import json
import os
import random
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
_loader = importlib.machinery.SourceFileLoader("kiri_icons", str(REPO_ROOT / "scripts/kiri-icons"))
_spec = importlib.util.spec_from_loader("kiri_icons", _loader)
ki = importlib.util.module_from_spec(_spec)
_loader.exec_module(ki)
png = ki.png

INK = {"Kiri": "#3B3934", "Dusk": "#D9D3C1"}
# The design's containers, as the shell passes them (Tokens.qml).
STYLE = {
    "size": 96, "grid": 40, "ink": INK, "font": "Noto Sans", "fontWeight": 700, "letterSize": [0.75, 0.6],
    "containers": {
        "circle": {"path": "M2 20a18 18 0 1 0 36 0a18 18 0 1 0 -36 0z", "glyph": [7, 7, 26, 26]},
        "screen": {"path": "M7 4h26a5 5 0 0 1 5 5v22a5 5 0 0 1 -5 5h-26a5 5 0 0 1 -5 -5v-22a5 5 0 0 1 5 -5z", "glyph": [7, 9, 26, 22]},
        "page": {"path": "M7 3h18l8 8v23a3 3 0 0 1-3 3H10a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3z", "cut": "M25 3v8h8z", "glyph": [12, 14, 16, 18]},
        "tool": {"path": "M8 2h24a6 6 0 0 1 6 6v24a6 6 0 0 1 -6 6h-24a6 6 0 0 1 -6 -6v-24a6 6 0 0 1 6 -6z", "glyph": [7, 7, 26, 26]},
    },
}


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{body}</svg>'


# A blue plate with a white bar in the middle: the bar is the logo.
PLATE = svg('<circle cx="32" cy="32" r="30" fill="#5865F2"/><rect x="24" y="16" width="16" height="32" fill="#FFFFFF"/>')
# No single plate colour (a green and a red half, about as dark), a white square in the middle.
TONES = svg('<rect x="2" y="2" width="30" height="60" fill="#1E5A1E"/><rect x="32" y="2" width="30" height="60" fill="#6A3A3A"/>'
            '<rect x="22" y="22" width="20" height="20" fill="#FFFFFF"/>')
# A dark plate with a thin light ring just inside its edge and a light dot in the middle.
RIM = svg('<circle cx="32" cy="32" r="30" fill="#222222"/><circle cx="32" cy="32" r="29" fill="none" stroke="#EEEEEE" stroke-width="0.8"/>'
          '<circle cx="32" cy="32" r="8" fill="#EEEEEE"/>')


# A disc shaded from blue to purple, with a white bar: only the bar is cut.
GRADIENT = svg('<defs><linearGradient id="g"><stop offset="0" stop-color="#2050C0"/><stop offset="1" stop-color="#8030A0"/>'
               '</linearGradient></defs><circle cx="32" cy="32" r="30" fill="url(#g)"/><rect x="26" y="16" width="12" height="32" fill="#FFFFFF"/>')
# A disc with a hole, and a white bar drawn into the hole: they meet in a see-through seam.
SEAM = svg('<path d="M2 32a30 30 0 1 0 60 0a30 30 0 1 0 -60 0zM24 16v32h16v-32z" fill="#303090" fill-rule="evenodd"/>'
           '<rect x="24" y="16" width="16" height="32" fill="#FFFFFF"/>')
# A disc with a soft, see-through glow around it, and a white bar.
GLOW = svg('<circle cx="32" cy="32" r="31" fill="#FFAA00" opacity="0.6"/><circle cx="32" cy="32" r="26" fill="#303090"/>'
           '<rect x="26" y="16" width="12" height="32" fill="#FFFFFF"/>')
# One colour, a triangle: nothing to cut, but the outline says what it is.
TRIANGLE = svg('<path d="M32 4L60 58H4z" fill="#2050C0"/>')
# One colour, a plain disc: says nothing.
DISC = svg('<circle cx="32" cy="32" r="30" fill="#2050C0"/>')


def noise():
    rnd = random.Random(7)
    cells = "".join(f'<rect x="{x}" y="{y}" width="2" height="2" fill="#{rnd.randrange(0x1000000):06X}"/>'
                    for y in range(0, 64, 2) for x in range(0, 64, 2))
    return svg(cells)


class Convert(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.cache = self.dir / "cache"
        self.cache.mkdir()
        self.style = ki.parse_style(json.dumps(STYLE))
        self.index = ki.IconIndex([])

    def tearDown(self):
        self.tmp.cleanup()

    def icon(self, name, text):
        p = self.dir / name
        p.write_text(text)
        return str(p)

    def serve(self, source, name="App", categories=(), letters=False):
        request = ki.check_request({"key": name, "source": source, "name": name, "categories": list(categories), "letters": letters})
        return ki.serve(request, self.style, self.cache, self.index, str(self.dir))

    def alpha(self, path, x, y):
        _, _, bpp, rows = png.load(path)
        return rows[y][x * bpp + 3]

    def colour(self, path, x, y):
        _, _, bpp, rows = png.load(path)
        return "#%02X%02X%02X" % tuple(rows[y][x * bpp:x * bpp + 3])

    def test_plate_logo_is_cut_out(self):
        result = self.serve(self.icon("plate.svg", PLATE))
        self.assertEqual(result["how"], "plate")
        kiri = result["files"]["Kiri"]
        # At 96 px a unit of the 64-unit drawing is 1.5 px: the bar covers 36 to 60 across.
        self.assertEqual(self.alpha(kiri, 48, 48), 0, "the logo is cut out")
        self.assertEqual(self.alpha(kiri, 16, 48), 255, "the plate is ink")
        self.assertEqual(self.colour(kiri, 16, 48), INK["Kiri"])
        self.assertEqual(self.colour(result["files"]["Dusk"], 16, 48), INK["Dusk"])
        self.assertEqual(self.alpha(kiri, 0, 0), 0, "outside the icon stays clear")

    def test_colours_without_a_plate(self):
        result = self.serve(self.icon("tones.svg", TONES))
        self.assertEqual(result["how"], "colours")
        self.assertEqual(self.alpha(result["files"]["Kiri"], 48, 48), 0)
        self.assertEqual(self.alpha(result["files"]["Kiri"], 9, 9), 255)

    def test_a_rim_is_not_cut(self):
        result = self.serve(self.icon("rim.svg", RIM))
        kiri = result["files"]["Kiri"]
        self.assertEqual(self.alpha(kiri, 48, 48), 0, "the dot is cut out")
        # The ring sits 0.6 to 1.4 units inside the edge: at 96 px, x = 3.9 to 5.1.
        self.assertGreater(self.alpha(kiri, 4, 48), 128, "the ring stays ink")

    def test_artwork_gets_initials(self):
        result = self.serve(self.icon("noise.svg", noise()), name="Elden Ring Nightreign", categories=["Game"])
        self.assertEqual(result["how"], "initials (artwork, not a logo)")

    def test_a_gradient_is_not_cut(self):
        result = self.serve(self.icon("gradient.svg", GRADIENT))
        kiri = result["files"]["Kiri"]
        self.assertEqual(self.alpha(kiri, 48, 48), 0, "the bar is cut out")
        for x in (14, 30, 66, 82):
            self.assertEqual(self.alpha(kiri, x, 20), 255, f"the gradient stays ink at x {x}")

    def test_a_seam_does_not_stop_the_cut(self):
        result = self.serve(self.icon("seam.svg", SEAM))
        self.assertEqual(self.alpha(result["files"]["Kiri"], 48, 48), 0)

    def test_a_glow_is_dropped(self):
        kiri = self.serve(self.icon("glow.svg", GLOW))["files"]["Kiri"]
        self.assertEqual(self.alpha(kiri, 4, 48), 0, "the glow around the disc is gone")
        self.assertEqual(self.alpha(kiri, 24, 48), 255)

    def test_a_distinctive_outline_is_the_logo(self):
        result = self.serve(self.icon("triangle.svg", TRIANGLE))
        self.assertEqual(result["how"], "outline")
        kiri = result["files"]["Kiri"]
        self.assertEqual(self.alpha(kiri, 48, 70), 255)
        self.assertEqual(self.alpha(kiri, 10, 10), 0)

    def test_a_plain_disc_gets_initials(self):
        result = self.serve(self.icon("disc.svg", DISC), categories=["Game"])
        self.assertEqual(result["how"], "initials (nothing inside a plain shape)")

    def test_unreadable_file_gets_initials(self):
        result = self.serve(self.icon("broken.png", "not a png"), name="Broken")
        self.assertEqual(result["how"], "initials (unreadable icon file)")
        self.assertTrue(Path(result["files"]["Kiri"]).is_file())

    def test_missing_icon_gets_initials(self):
        self.assertEqual(self.serve("no-such-icon")["how"], "initials (no icon file)")

    def test_initials_in_the_container_for_the_kind(self):
        page = self.serve("", name="Notes", categories=["Office"], letters=True)
        self.assertEqual(page["how"], "initials (asked for)")
        kiri = page["files"]["Kiri"]
        # On the 40-unit grid at 96 px a unit is 2.4 px. The page's fold (around 29, 6) is
        # cut; its body (around 10, 30) is ink; left of it (around 4, 20) is clear.
        self.assertEqual(self.alpha(kiri, round(29 * 2.4), round(6 * 2.4)), 0)
        self.assertEqual(self.alpha(kiri, round(10 * 2.4), round(30 * 2.4)), 255)
        self.assertEqual(self.alpha(kiri, round(4 * 2.4), round(20 * 2.4)), 0)
        circle = self.serve("", name="Game", categories=["Game"], letters=True)["files"]["Kiri"]
        # The circle leaves the corners clear; the tool shape doesn't.
        self.assertEqual(self.alpha(circle, 7, 7), 0)
        tool = self.serve("", name="Tool", categories=["Utility"], letters=True)["files"]["Kiri"]
        self.assertEqual(self.alpha(tool, 12, 12), 255)

    def test_cached_results_are_reused(self):
        source = self.icon("plate.svg", PLATE)
        first = self.serve(source)
        stamp = os.stat(first["files"]["Kiri"]).st_mtime_ns
        second = self.serve(source)
        self.assertEqual(first, second)
        self.assertEqual(os.stat(second["files"]["Kiri"]).st_mtime_ns, stamp)

    def test_upper_case_png_is_read(self):
        source = self.icon("plate.svg", PLATE)
        png_file = self.dir / "Plate.PNG"
        self.assertTrue(ki.run_rsvg(source, 64, png_file))
        self.assertNotRegex(self.serve(str(png_file))["how"], "^initials")

    def test_a_logo_does_not_depend_on_the_name(self):
        source = self.icon("plate.svg", PLATE)
        self.assertEqual(self.serve(source, name="One")["files"], self.serve(source, name="Two")["files"])

    def test_same_initials_share_files(self):
        one = self.serve("", name="Kiri Test", letters=True)
        two = self.serve("", name="Kiri Tray", letters=True)
        self.assertEqual(one["files"], two["files"])
        self.assertNotEqual(one["files"], self.serve("", name="Other", letters=True)["files"])

    def test_a_logo_that_needs_initials_keeps_the_reason(self):
        source = self.icon("disc.svg", DISC)
        first = self.serve(source, name="Disc")
        self.assertEqual(first["how"], "initials (nothing inside a plain shape)")
        again = self.serve(source, name="Disc")
        self.assertEqual(again, first)
        self.assertEqual(self.serve("", name="Disc", letters=True)["files"], first["files"])

    def test_an_empty_cached_file_is_made_again(self):
        source = self.icon("plate.svg", PLATE)
        first = self.serve(source)
        Path(first["files"]["Kiri"]).write_bytes(b"")
        self.assertGreater(os.stat(self.serve(source)["files"]["Kiri"]).st_size, 0)

    def test_an_empty_name_gets_a_question_mark(self):
        request = ki.check_request({"key": "k", "name": "", "letters": True})
        self.assertEqual(ki.initials(request["name"]), "?")

    def test_runs_at_once_share_the_cache(self):
        # Eight converters on one cache, all making the same files: every answer is whole.
        source = self.icon("plate.svg", PLATE)
        reqs = [json.dumps({"key": f"k{i}", "source": source, "name": "App"}) for i in range(3)]
        reqs.append(json.dumps({"key": "l", "letters": True, "name": "Letters"}))
        runs = [subprocess.Popen([sys.executable, "-I", str(REPO_ROOT / "scripts/kiri-icons"), "render", "--cache", str(self.cache),
                                  "--style", json.dumps(STYLE), *reqs], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
                for _ in range(8)]
        for run in runs:
            out, err = run.communicate(timeout=120)
            self.assertEqual(run.returncode, 0, err)
            for line in out.splitlines():
                result = json.loads(line)
                self.assertNotIn("error", result)
                self.assertTrue(all(os.stat(f).st_size > 0 for f in result["files"].values()))
        self.assertEqual([p for p in os.listdir(self.cache) if p.endswith(".tmp") or p.endswith(".svg")], [])

    def test_a_changed_icon_is_made_again(self):
        source = self.icon("plate.svg", PLATE)
        first = self.serve(source)
        Path(source).write_text(TONES)
        os.utime(source, ns=(1, 10**18))
        self.assertNotEqual(first["files"]["Kiri"], self.serve(source)["files"]["Kiri"])


class Lookup(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def put(self, rel):
        p = self.home / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text("x")
        return p

    def test_scalable_wins_and_symbolic_is_skipped(self):
        data = ".local/share/icons/hicolor"
        self.put(f"{data}/48x48/apps/foo.png")
        svg_file = self.put(f"{data}/scalable/apps/foo.svg")
        self.put(f"{data}/symbolic/apps/bar.svg")
        index = ki.IconIndex(ki.icon_roots({"HOME": str(self.home), "XDG_DATA_DIRS": str(self.home / "none")}))
        self.assertEqual(ki.resolve("foo", index), svg_file)
        self.assertEqual(ki.resolve("foo.png", index), svg_file)
        self.assertIsNone(ki.resolve("bar", index))
        self.assertIsNone(ki.resolve("../foo", index))

    def test_largest_svg_folder(self):
        data = ".local/share/icons/hicolor"
        self.put(f"{data}/16x16/apps/foo.svg")
        big = self.put(f"{data}/64x64/apps/foo.svg")
        self.put(f"{data}/32x32/apps/foo.png")
        index = ki.IconIndex(ki.icon_roots({"HOME": str(self.home), "XDG_DATA_DIRS": str(self.home / "none")}))
        self.assertEqual(ki.resolve("foo", index), big)

    def test_symbolic_only_inside_the_root(self):
        home = self.home / "symbolic"
        p = home / ".local/share/icons/hicolor/48x48/apps/foo.png"
        p.parent.mkdir(parents=True)
        p.write_text("x")
        index = ki.IconIndex(ki.icon_roots({"HOME": str(home), "XDG_DATA_DIRS": str(self.home / "none")}))
        self.assertEqual(ki.resolve("foo", index), p)

    def test_own_folder_first(self):
        data = ".local/share/icons/hicolor"
        self.put(f"{data}/scalable/apps/foo.svg")
        own = self.put("app/icons/foo.png")
        index = ki.IconIndex(ki.icon_roots({"HOME": str(self.home), "XDG_DATA_DIRS": str(self.home / "none")}))
        self.assertEqual(ki.resolve("foo", index, str(own.parent)), own)
        self.assertNotEqual(ki.resolve("foo", index, "relative"), own)
        self.assertIsNone(ki.resolve("..", index, str(own.parent)))

    def test_largest_png(self):
        data = ".local/share/icons/hicolor"
        self.put(f"{data}/48x48/apps/foo.png")
        big = self.put(f"{data}/256x256/apps/foo.png")
        index = ki.IconIndex(ki.icon_roots({"HOME": str(self.home), "XDG_DATA_DIRS": str(self.home / "none")}))
        self.assertEqual(ki.resolve("foo", index), big)

    def test_absolute_path(self):
        p = self.put("icon.svg")
        self.assertEqual(ki.resolve(str(p), ki.IconIndex([])), p)
        self.assertIsNone(ki.resolve(str(self.home / "missing.svg"), ki.IconIndex([])))


class Words(unittest.TestCase):
    def test_initials(self):
        self.assertEqual(ki.initials("ELDEN RING NIGHTREIGN"), "ER")
        self.assertEqual(ki.initials("Discord"), "D")
        self.assertEqual(ki.initials("btop++"), "B")
        self.assertEqual(ki.initials("Overwatch®"), "O")
        self.assertEqual(ki.initials("YouTube Music Desktop App"), "YM")
        self.assertEqual(ki.initials("+++"), "?")

    def test_kind(self):
        self.assertEqual(ki.kind_for(["Network", "WebBrowser"]), "circle")
        self.assertEqual(ki.kind_for(["Game"]), "circle")
        self.assertEqual(ki.kind_for(["System", "TerminalEmulator"]), "screen")
        self.assertEqual(ki.kind_for(["Utility", "TextEditor"]), "screen")
        self.assertEqual(ki.kind_for(["Office"]), "page")
        self.assertEqual(ki.kind_for(["Utility"]), "tool")
        self.assertEqual(ki.kind_for([]), "tool")


class Requests(unittest.TestCase):
    def run_main(self, args, lines=""):
        out = io.StringIO()
        with contextlib.redirect_stderr(io.StringIO()):
            code = ki.main(args, io.StringIO(lines), out, {"HOME": "/nonexistent"})
        return code, [json.loads(line) for line in out.getvalue().splitlines()]

    def test_usage(self):
        self.assertEqual(self.run_main([])[0], 2)
        self.assertEqual(self.run_main(["render", "--cache", "relative", "--style", json.dumps(STYLE)])[0], 2)
        self.assertEqual(self.run_main(["render", "--cache", "/tmp/x", "--style", "{}"])[0], 2)

    def test_rsvg_convert_is_installed(self):
        self.assertIsNotNone(shutil.which("rsvg-convert"), "rsvg-convert (librsvg) is needed by kiri-icons")

    def test_check(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(self.run_main(["check", "--cache", tmp + "/icons"])[0], 0)
            blocked = Path(tmp) / "file"
            blocked.write_text("x")
            self.assertEqual(self.run_main(["check", "--cache", str(blocked / "icons")])[0], ki.CANT_WORK)
            self.assertEqual(self.run_main(["render", "--cache", str(blocked / "icons"), "--style", json.dumps(STYLE), "{}"])[0],
                             ki.CANT_WORK)
            self.assertEqual(self.run_main(["check", "--cache", "relative"])[0], 2)

    def test_bad_style_values(self):
        bad = dict(STYLE, ink={"Kiri": "red", "Dusk": "#000000"})
        with self.assertRaises(ki.RequestError):
            ki.parse_style(json.dumps(bad))
        bad = json.loads(json.dumps(STYLE))
        bad["containers"]["circle"]["path"] = '"/><script/>'
        with self.assertRaises(ki.RequestError):
            ki.parse_style(json.dumps(bad))

    def test_bad_requests_are_answered(self):
        with tempfile.TemporaryDirectory() as tmp:
            lines = "not json\n" + json.dumps({"source": "x"}) + "\n" + json.dumps({"key": "ok", "letters": True, "name": "Ok"}) + "\n"
            code, results = self.run_main(["render", "--cache", tmp, "--style", json.dumps(STYLE)], lines)
        self.assertEqual(code, 1)
        self.assertEqual(len(results), 3)
        self.assertIn("error", results[0])
        self.assertIn("error", results[1])
        self.assertEqual(results[2]["key"], "ok")
        self.assertEqual(results[2]["how"], "initials (asked for)")

    def test_requests_as_arguments(self):
        with tempfile.TemporaryDirectory() as tmp:
            one = json.dumps({"key": "a", "letters": True, "name": "Ay"})
            two = json.dumps({"key": "b", "letters": True, "name": "Bee"})
            code, results = self.run_main(["render", "--cache", tmp, "--style", json.dumps(STYLE), one, two], "ignored\n")
        self.assertEqual(code, 0)
        self.assertEqual([r["key"] for r in results], ["a", "b"])


if __name__ == "__main__":
    unittest.main()
