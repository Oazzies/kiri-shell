"""Unit tests for scripts/kiri-displays: monitors are matched by make, model and serial,
the kanshi config is written per set of monitors, and a kanshi config of the user's own is
never replaced. Never runs wlr-randr, kanshi or notify-send. Run by scripts/check."""

import importlib.machinery
import importlib.util
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
_loader = importlib.machinery.SourceFileLoader("kiri_displays", str(REPO_ROOT / "scripts/kiri-displays"))
_spec = importlib.util.spec_from_loader("kiri_displays", _loader)
kd = importlib.util.module_from_spec(_spec)
_loader.exec_module(kd)


def output(name, make=None, model=None, serial=None, x=0, y=0, scale=1.0, enabled=True,
           width=2560, height=1440, refresh=143.912, transform="normal"):
    """A wlr-randr --json output, as wlr-randr 0.5.0 writes one."""
    return {
        "name": name, "description": "", "make": make, "model": model, "serial": serial,
        "physical_size": {"width": 0, "height": 0}, "enabled": enabled,
        "modes": [{"width": width, "height": height, "refresh": refresh, "preferred": True, "current": True}],
        "position": {"x": x, "y": y}, "transform": transform, "scale": scale, "adaptive_sync": False,
    }


# Two monitors side by side, the right one first, as wlr-randr may list them.
DELL = output("DP-3", "Dell Inc.", "DELL U2720Q", "ABC123", x=2560, scale=1.5, width=3840, height=2160, refresh=59.997)
OTHER = output("DP-2", "GIGA-BYTE TECHNOLOGY CO., LTD.", "G27Q", "0x0001", x=0)


class Criteria(unittest.TestCase):
    def test_make_model_serial(self):
        self.assertEqual(kd.criteria(DELL), "Dell Inc. DELL U2720Q ABC123")

    def test_missing_part_is_unknown(self):
        self.assertEqual(kd.criteria(output("DP-1", "Acme", "X1", None)), "Acme X1 Unknown")

    def test_nothing_reported_uses_the_connector(self):
        self.assertEqual(kd.criteria(output("HEADLESS-1")), "HEADLESS-1")

    def test_unsafe_characters_use_the_connector(self):
        self.assertEqual(kd.criteria(output("DP-1", "Acme", 'Model "Q"', "1")), "DP-1")
        self.assertEqual(kd.criteria(output("DP-1", "Acme", "X*", "1")), "DP-1")


class Layout(unittest.TestCase):
    def test_sorted_with_modes(self):
        layout = kd.layout_from_randr([DELL, OTHER])
        self.assertEqual([o["criteria"] for o in layout], ["Dell Inc. DELL U2720Q ABC123", "GIGA-BYTE TECHNOLOGY CO., LTD. G27Q 0x0001"])
        self.assertEqual(layout[0]["mode"], "3840x2160@59.997Hz")
        self.assertEqual(layout[0]["position"], [2560, 0])
        self.assertEqual(layout[0]["scale"], 1.5)

    def test_moved_to_the_origin(self):
        # wdisplays leaves screens wherever they're dropped; games that place their own window
        # (Overwatch through Wine) assume the layout starts at 0,0 and land off every screen.
        layout = kd.layout_from_randr([
            output("DP-3", "A", "B", "1", x=1457, y=1761, scale=1.5, width=3840, height=2160),
            output("DP-2", "A", "B", "2", x=4017, y=1761),
            output("DP-1", "A", "B", "3", x=0, y=0, enabled=False),
        ])
        self.assertEqual([o["position"] for o in layout], [[0, 0], [2560, 0], [0, 0]])

    def test_moved_to_the_origin_by_each_axis(self):
        layout = kd.layout_from_randr([
            output("DP-1", "A", "B", "1", x=100, y=500),
            output("DP-2", "A", "B", "2", x=2660, y=300),
        ])
        self.assertEqual([o["position"] for o in layout], [[0, 200], [2560, 0]])

    def test_off_output_has_no_mode(self):
        layout = kd.layout_from_randr([output("DP-1", "A", "B", "C", enabled=False)])
        self.assertFalse(layout[0]["enabled"])
        self.assertIsNone(layout[0]["mode"])

    def test_no_refresh(self):
        self.assertEqual(kd.layout_from_randr([output("HEADLESS-1", refresh=0.0, width=1280, height=720)])[0]["mode"], "1280x720")

    def test_bad_input(self):
        for bad in ({}, [], [{"enabled": True}]):
            with self.assertRaises(kd.DisplayError):
                kd.layout_from_randr(bad)

    def test_odd_shapes_are_reported_not_raised(self):
        # Each would raise something other than DisplayError if read as it is, which the
        # launcher entry (no terminal) would show nobody.
        odd = [
            dict(output("DP-1"), modes=[{"current": True}]),
            dict(output("DP-1"), modes=["2560x1440"]),
            dict(output("DP-1"), position={"x": "left"}),
            dict(output("DP-1"), scale="big"),
        ]
        for bad in odd:
            with self.assertRaises(kd.DisplayError):
                kd.layout_from_randr([bad])

    def test_null_modes_and_position_read_as_none(self):
        layout = kd.layout_from_randr([dict(output("DP-1"), modes=None, position=None)])
        self.assertIsNone(layout[0]["mode"])
        self.assertEqual(layout[0]["position"], [0, 0])


class Render(unittest.TestCase):
    def test_profile(self):
        config = kd.render({"k": kd.layout_from_randr([DELL, OTHER])})
        self.assertEqual(config, "profile kiri-1 {\n"
                         '\toutput "Dell Inc. DELL U2720Q ABC123" enable mode 3840x2160@59.997Hz position 2560,0 scale 1.5 transform normal\n'
                         '\toutput "GIGA-BYTE TECHNOLOGY CO., LTD. G27Q 0x0001" enable mode 2560x1440@143.912Hz position 0,0 scale 1 transform normal\n'
                         "}\n")

    def test_never_sets_adaptive_sync(self):
        self.assertNotIn("adaptive_sync", kd.render({"k": kd.layout_from_randr([DELL])}))

    def test_disabled(self):
        config = kd.render({"k": kd.layout_from_randr([output("DP-1", "A", "B", "C", enabled=False)])})
        self.assertIn('\toutput "A B C" disable\n', config)

    def test_one_profile_per_set_of_monitors(self):
        config = kd.render({"b": kd.layout_from_randr([DELL]), "a": kd.layout_from_randr([DELL, OTHER])})
        self.assertEqual(config.count("profile kiri-"), 2)
        self.assertLess(config.index("profile kiri-1"), config.index("profile kiri-2"))


class SaveAndForget(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = Path(self.dir.name)
        self.paths = kd.Paths({"HOME": str(self.home)})
        self.lines = []
        self.warnings = []

    def tearDown(self):
        self.dir.cleanup()

    def save(self, randr, dry_run=False):
        return kd.save(self.paths, randr, dry_run, self.lines.append, self.warnings.append)

    def test_paths_follow_xdg(self):
        p = kd.Paths({"HOME": "/h", "XDG_CONFIG_HOME": "/c", "XDG_STATE_HOME": "relative"})
        self.assertEqual(p.config, Path("/c/kanshi/config"))
        self.assertEqual(p.store, Path("/h/.local/state/kiri-shell/displays.json"), "a relative XDG path is ignored")

    def test_save_writes_config_store_and_record(self):
        config = self.save([DELL, OTHER])
        self.assertEqual(self.paths.config.read_text(), config)
        self.assertTrue(self.paths.store.is_file())
        self.assertTrue(kd.config_is_kiris(self.paths))

    def test_dry_run_writes_nothing(self):
        self.save([DELL, OTHER], dry_run=True)
        self.assertFalse(self.paths.config.exists())
        self.assertFalse(self.paths.store.exists())
        self.assertIn("profile kiri-1", self.lines[0])

    def test_layouts_for_other_monitors_are_kept(self):
        self.save([DELL, OTHER])
        config = self.save([DELL])
        self.assertEqual(config.count("profile kiri-"), 2)
        moved = dict(DELL, position={"x": 0, "y": 0})
        config = self.save([moved])
        self.assertEqual(config.count("profile kiri-"), 2, "the same monitors replace their own layout")

    def test_users_own_config_is_left_alone(self):
        self.paths.config.parent.mkdir(parents=True)
        self.paths.config.write_text("profile mine {\n\toutput * enable\n}\n")
        with self.assertRaises(kd.DisplayError):
            self.save([DELL])
        self.assertIn("profile mine", self.paths.config.read_text())

    def test_edited_config_is_left_alone(self):
        self.save([DELL])
        self.paths.config.write_text(self.paths.config.read_text() + "# mine\n")
        with self.assertRaises(kd.DisplayError):
            self.save([DELL, OTHER])

    def test_damaged_store_starts_afresh(self):
        self.paths.store.parent.mkdir(parents=True)
        self.paths.store.write_text("{ not json")
        self.save([DELL])
        self.assertEqual(len(self.warnings), 1)

    def test_forget_removes_only_kiris(self):
        self.save([DELL])
        kd.forget(self.paths, False, self.lines.append)
        self.assertFalse(self.paths.config.exists())
        self.assertFalse(self.paths.store.exists())
        self.assertFalse(self.paths.record.exists())

    def test_forget_removes_the_folder_it_emptied(self):
        self.save([DELL])
        kd.forget(self.paths, False, self.lines.append)
        self.assertFalse(self.paths.config.parent.exists())

    def test_forget_keeps_an_empty_folder_of_the_users(self):
        self.paths.config.parent.mkdir(parents=True)
        kd.forget(self.paths, False, self.lines.append)
        self.assertTrue(self.paths.config.parent.is_dir())

    def test_forget_keeps_the_users_config(self):
        self.save([DELL])
        self.paths.config.write_text("profile mine {}\n")
        kd.forget(self.paths, False, self.lines.append)
        self.assertTrue(self.paths.config.exists())
        self.assertFalse(self.paths.store.exists())

    def test_is_saved(self):
        self.assertFalse(kd.is_saved(self.paths, [DELL, OTHER], self.warnings.append), "nothing kept yet")
        self.save([DELL, OTHER])
        self.assertTrue(kd.is_saved(self.paths, [OTHER, DELL], self.warnings.append), "the order wlr-randr lists them in")
        moved = dict(DELL, position={"x": 0, "y": 1440})
        self.assertFalse(kd.is_saved(self.paths, [moved, OTHER], self.warnings.append), "moved")
        faster = dict(OTHER, modes=[dict(OTHER["modes"][0], refresh=164.999)])
        self.assertFalse(kd.is_saved(self.paths, [DELL, faster], self.warnings.append), "another refresh rate")
        self.paths.config.write_text(self.paths.config.read_text() + "# mine\n")
        self.assertFalse(kd.is_saved(self.paths, [DELL, OTHER], self.warnings.append), "the config was edited")

    def test_users_own_config_is_its_own_error(self):
        self.paths.config.parent.mkdir(parents=True)
        self.paths.config.write_text("profile mine {}\n")
        with self.assertRaises(kd.UsersOwnConfig):
            self.save([DELL])

    def test_usage(self):
        self.assertEqual(kd.main([], {"HOME": str(self.home)}), 2)
        self.assertEqual(kd.main(["load"], {"HOME": str(self.home)}), 2)
        self.assertEqual(kd.main(["forget", "--auto"], {"HOME": str(self.home)}), 2)
        self.assertEqual(kd.main(["save", "--auto", "--dry-run"], {"HOME": str(self.home)}), 2)


if __name__ == "__main__":
    unittest.main()
