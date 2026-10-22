// Unit tests for src/desktop/DesktopLayout.js: the design's 1920×1080 frame scaled to fit
// screens of other sizes and shapes, centred.
import QtQuick
import QtTest
import "../../src/desktop/DesktopLayout.js" as DesktopLayout

TestCase {
    // The design's numbers (design/Main.dc.html), as Tokens holds them.
    readonly property var design: ({
            "frameWidth": 1920,
            "frameHeight": 1080,
            "sunX": 610,
            "sunY": 160,
            "sunSize": 710,
            "clockTop": 78,
            "centreOffset": 5,
            "dateGap": 6,
            "clockSize": 224,
            "dateSize": 18
        })

    function near(actual, expected, what) {
        fuzzyCompare(actual, expected, 1e-6, what);
    }

    function test_designFrameIsTheDesign() {
        const l = DesktopLayout.layout(1920, 1080, design);
        near(l.scale, 1, "scale");
        near(l.centreX, 965, "centre");
        near(l.sunX, 610, "sun x");
        near(l.sunY, 160, "sun y");
        near(l.sunSize, 710, "sun size");
        near(l.clockTop, 78, "clock top");
        near(l.clockSize, 224, "clock size");
        near(l.dateGap, 6, "date gap");
        near(l.dateSize, 18, "date size");
        // The sun is centred on the clock's centre line.
        near(l.sunX + l.sunSize / 2, l.centreX, "sun centred on the clock");
    }

    function test_owner1440p() {
        const l = DesktopLayout.layout(2560, 1440, design);
        near(l.scale, 4 / 3, "scale");
        near(l.sunSize, 710 * 4 / 3, "sun size");
        near(l.sunX, 610 * 4 / 3, "sun x");
        near(l.clockTop, 78 * 4 / 3, "clock top");
        near(l.clockSize, 224 * 4 / 3, "clock size");
    }

    function test_ownerScaled4k() {
        // 3840×2160 at scale 1.45, as the compositor reports it: 2649×1490 logical (rounded).
        const l = DesktopLayout.layout(2649, 1490, design);
        near(l.scale, Math.min(2649 / 1920, 1490 / 1080), "scale");
        verify(Math.abs(l.sunSize - 980) < 1, "sun about 980 px: " + l.sunSize);
        verify(Math.abs(l.centreX - (2649 / 2 + 5 * l.scale)) < 1e-6, "centre");
    }

    function test_testSession720p() {
        const l = DesktopLayout.layout(1280, 720, design);
        near(l.scale, 2 / 3, "scale");
        near(l.sunY, 160 * 2 / 3, "sun y");
    }

    function test_tallerScreenIsCentredVertically() {
        const l = DesktopLayout.layout(1920, 1200, design);
        near(l.scale, 1, "scale follows the width");
        near(l.sunY, 60 + 160, "60 px of wallpaper above the frame");
        near(l.clockTop, 60 + 78, "clock top");
        near(l.centreX, 965, "centre");
    }

    function test_widerScreenIsCentredHorizontally() {
        const l = DesktopLayout.layout(3440, 1440, design);
        near(l.scale, 4 / 3, "scale follows the height");
        near(l.centreX, 440 + 965 * 4 / 3, "440 px of wallpaper left of the frame");
        near(l.sunY, 160 * 4 / 3, "sun y");
    }

    function test_noSize() {
        compare(DesktopLayout.layout(0, 1080, design), null);
        compare(DesktopLayout.layout(1920, -1, design), null);
        compare(DesktopLayout.layout(NaN, 1080, design), null);
    }

    name: "DesktopLayout"
}
