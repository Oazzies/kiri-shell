// Unit tests for src/services/ScreenModel.js: which screen is the main one.
import QtQuick
import QtTest
import "../../src/services/ScreenModel.js" as ScreenModel

TestCase {
    // Two monitors side by side, listed right one first, as Quickshell may list them.
    readonly property var screens: [
        {
            "name": "DP-3",
            "model": "DELL U2720Q",
            "x": 2560,
            "y": 0
        },
        {
            "name": "DP-2",
            "model": "GIGABYTE G27Q",
            "x": 0,
            "y": 0
        }
    ]

    function test_leftmostByDefault() {
        compare(ScreenModel.mainIndex(screens, ""), 1);
        compare(ScreenModel.mainIndex(screens, undefined), 1);
    }

    function test_byConnectorName() {
        compare(ScreenModel.mainIndex(screens, "DP-3"), 0);
        compare(ScreenModel.mainIndex(screens, " DP-3 "), 0, "spaces around it are ignored");
    }

    function test_byModel() {
        compare(ScreenModel.mainIndex(screens, "DELL U2720Q"), 0);
    }

    function test_nameWinsOverModel() {
        const odd = [
            {
                "name": "A",
                "model": "B",
                "x": 0,
                "y": 0
            },
            {
                "name": "B",
                "model": "C",
                "x": 100,
                "y": 0
            }
        ];
        compare(ScreenModel.mainIndex(odd, "B"), 1);
    }

    function test_unpluggedFallsBackToLeftmost() {
        compare(ScreenModel.mainIndex(screens, "HDMI-A-1"), 1);
        compare(ScreenModel.mainIndex([screens[0]], "DP-2"), 0, "the one left takes over");
    }

    function test_topOfAColumn() {
        const column = [
            {
                "name": "low",
                "model": "",
                "x": 0,
                "y": 1080
            },
            {
                "name": "high",
                "model": "",
                "x": 0,
                "y": 0
            }
        ];
        compare(ScreenModel.mainIndex(column, ""), 1);
    }

    function test_noScreens() {
        compare(ScreenModel.mainIndex([], "DP-3"), -1);
        compare(ScreenModel.mainIndex(null, ""), -1);
    }

    name: "ScreenModel"
}
