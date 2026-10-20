// Unit tests for src/theme/IconData.js: every icon builds a complete SVG document with its
// colour slots filled, and unknown names fail soft.
import QtQuick
import QtTest
import "../../src/theme/IconData.js" as IconData

TestCase {
    function test_everyIconIsComplete() {
        const names = IconData.names();
        verify(names.length > 0);
        for (const name of names) {
            const svg = IconData.svg(name, "fg-colour", "cut-colour");
            verify(svg.startsWith("<svg "), name + " starts with <svg");
            verify(svg.endsWith("</svg>"), name + " ends with </svg>");
            verify(svg.indexOf("@") === -1, name + " has no unfilled colour slot");
            verify(svg.indexOf("fg-colour") !== -1, name + " uses the ink colour");
            // Every element is either self-closing or closed: the count of "<" matches ">".
            compare((svg.match(/</g) || []).length, (svg.match(/>/g) || []).length, name + " tags balance");
        }
    }

    function test_gridsArePositive() {
        for (const name of IconData.names()) {
            const g = IconData.grid(name);
            verify(g.w > 0 && g.h > 0, name + " has a grid");
        }
    }

    function test_appIconsUseTheFortyGrid() {
        for (const name of ["settings", "monitor", "mixer", "games", "files", "terminal", "notes", "browser", "code", "music", "screenshot", "night", "app"]) {
            verify(IconData.has(name), name + " exists");
            compare(IconData.grid(name).w, 40, name);
        }
    }

    function test_unknownName() {
        verify(!IconData.has("nope"));
        compare(IconData.svg("nope", "a", "b"), "");
        compare(IconData.grid("nope"), null);
    }

    function test_prototypeNamesAreNotIcons() {
        verify(!IconData.has("toString"));
        verify(!IconData.has("constructor"));
    }

    name: "IconData"
}
