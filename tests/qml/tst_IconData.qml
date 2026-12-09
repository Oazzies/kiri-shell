// Unit tests for src/theme/IconData.js: every icon converts to paintable parts with only
// colour slots for colours, circles, rects and dashes convert as SVG draws them, and unknown
// names fail soft.
import QtQuick
import QtTest
import "../../src/theme/IconData.js" as IconData

TestCase {
    function test_everyIconConverts() {
        const names = IconData.names();
        verify(names.length > 0);
        for (const name of names) {
            const parts = IconData.shapes(name);
            verify(parts.length > 0, name + " has parts");
            let usesInk = false;
            for (const part of parts) {
                compare(part.error, undefined, name + ": " + part.error);
                verify(part.d.length > 0, name + " part has path data");
                verify(part.fill !== "none" || part.stroke !== "none", name + " part paints something");
                verify(part.width > 0, name + " stroke width");
                verify(["butt", "round", "square"].indexOf(part.cap) >= 0, name + " cap " + part.cap);
                verify(["miter", "round", "bevel"].indexOf(part.join) >= 0, name + " join " + part.join);
                usesInk = usesInk || part.fill === "fg" || part.stroke === "fg";
            }
            verify(usesInk, name + " uses the ink colour");
        }
    }

    function test_circleStartsRightAndGoesClockwise() {
        // The dashed ring of Kiri's old settings icon.
        const ring = IconData.parse('<circle cx="20" cy="20" r="16" fill="none" stroke="@fg@" stroke-width="3.5" stroke-dasharray="4.2 2.1"/>')[0];
        compare(ring.d, "M36 20A16 16 0 1 1 4 20A16 16 0 1 1 36 20Z");
        compare(ring.fill, "none");
        compare(ring.stroke, "fg");
        compare(ring.width, 3.5);
        // stroke-dasharray="4.2 2.1" at width 3.5, in stroke widths.
        compare(ring.dash.length, 2);
        fuzzyCompare(ring.dash[0], 1.2, 1e-9);
        fuzzyCompare(ring.dash[1], 0.6, 1e-9);
    }

    function test_roundedRect() {
        const body = IconData.parse('<rect x="2" y="4" width="36" height="32" rx="5" fill="@fg@"/>')[0];
        compare(body.d, "M7 4H33A5 5 0 0 1 38 9V31A5 5 0 0 1 33 36H7A5 5 0 0 1 2 31V9A5 5 0 0 1 7 4Z");
        compare(body.fill, "fg");
        compare(body.stroke, "none");
        compare(body.dash.length, 0);
    }

    function test_strokeStyles() {
        // The old monitor icon's pulse line: round caps and joins, in the cut-out colour.
        const pulse = IconData.parse('<path d="M7 21h7l3-6 5 12 3-6h8" fill="none" stroke="@cut@" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>')[0];
        compare(pulse.stroke, "cut");
        compare(pulse.cap, "round");
        compare(pulse.join, "round");
        compare(pulse.width, 2.4);
    }

    function test_unreadableMarkupIsReported() {
        const parts = IconData.parse('<circle cx="1" cy="1" r="1" fill="@fg@"/><path d="M0 0h1" stroke="@fg@"></path>');
        compare(parts.length, 2);
        compare(parts[0].error, undefined);
        verify(parts[1].error.indexOf("can't read") >= 0, parts[1].error);
    }

    function test_unknownElementAndColourAreReported() {
        verify(IconData.parse('<ellipse cx="1" cy="1" rx="1" fill="@fg@"/>')[0].error !== undefined);
        verify(IconData.parse('<circle cx="1" cy="1" r="1" fill="#000"/>')[0].error !== undefined);
        verify(IconData.parse('<circle cx="1" cy="1" r="1" opacity="0.5" fill="@fg@"/>')[0].error !== undefined);
    }

    function test_gridsArePositive() {
        for (const name of IconData.names()) {
            const g = IconData.grid(name);
            verify(g.w > 0 && g.h > 0, name + " has a grid");
        }
    }

    function test_appIconsUseTheFortyGrid() {
        for (const name of ["night", "settings", "app", "home", "documents", "downloads", "pictures", "textFile", "image", "archive", "trash"]) {
            verify(IconData.has(name), name + " exists");
            compare(IconData.grid(name).w, 40, name);
        }
    }

    // Settings came back in Phase 11b, for the bar's settings button.
    function test_appIconsAreGone() {
        for (const name of ["monitor", "mixer", "games", "files", "terminal", "notes", "browser", "code", "music", "screenshot"])
            verify(!IconData.has(name), name + " was dropped in Phase 9");
    }

    function test_unknownName() {
        verify(!IconData.has("nope"));
        compare(IconData.shapes("nope").length, 0);
        compare(IconData.grid("nope"), null);
    }

    function test_prototypeNamesAreNotIcons() {
        verify(!IconData.has("toString"));
        verify(!IconData.has("constructor"));
    }

    name: "IconData"
}
