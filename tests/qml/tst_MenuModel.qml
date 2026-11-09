// Unit tests for src/components/MenuModel.js: which entries can be chosen, moving with the
// keys, and when labels make room for check marks.
import QtQuick
import QtTest
import "../../src/components/MenuModel.js" as MenuModel

TestCase {
    readonly property var items: [
        {
            "text": "Open"
        },
        {
            "separator": true
        },
        {
            "text": "Not now",
            "disabled": true
        },
        {
            "text": "Start with the session",
            "check": "checkbox",
            "checked": true
        },
        {
            "text": "More",
            "submenu": true
        }
    ]

    function test_choosable() {
        verify(MenuModel.choosable(items, 0));
        verify(!MenuModel.choosable(items, 1), "separator");
        verify(!MenuModel.choosable(items, 2), "disabled");
        verify(MenuModel.choosable(items, 3));
        verify(MenuModel.choosable(items, 4), "a submenu entry can be chosen");
        verify(!MenuModel.choosable(items, -1));
        verify(!MenuModel.choosable(items, 5));
    }

    function test_stepSkipsSeparatorsAndDisabled() {
        compare(MenuModel.step(items, 0, 1), 3);
        compare(MenuModel.step(items, 3, -1), 0);
    }

    function test_stepWraps() {
        compare(MenuModel.step(items, 4, 1), 0);
        compare(MenuModel.step(items, 0, -1), 4);
    }

    function test_stepFromNothing() {
        compare(MenuModel.step(items, -1, 1), 0);
        compare(MenuModel.step(items, -1, -1), 4);
    }

    function test_stepWithNothingChoosable() {
        const none = [
            {
                "separator": true
            },
            {
                "text": "Off",
                "disabled": true
            }
        ];
        compare(MenuModel.step(none, -1, 1), -1);
        compare(MenuModel.step([], -1, 1), -1);
    }

    function test_sameShape() {
        const two = [
            {
                "text": "A"
            },
            {
                "separator": true
            }
        ];
        verify(MenuModel.sameShape(two, [
            {
                "text": "B",
                "checked": true
            },
            {
                "separator": true
            }
        ]), "new text or marks keep the shape");
        verify(!MenuModel.sameShape(two, [
            {
                "text": "A"
            }
        ]), "fewer entries");
        verify(!MenuModel.sameShape(two, [
            {
                "separator": true
            },
            {
                "text": "A"
            }
        ]), "a separator moved");
        verify(MenuModel.sameShape([], []));
    }

    function test_hasMarks() {
        verify(MenuModel.hasMarks(items));
        verify(MenuModel.hasMarks([
            {
                "text": "A",
                "check": "radio"
            }
        ]));
        verify(!MenuModel.hasMarks([
            {
                "text": "A"
            }
        ]));
    }

    name: "MenuModel"
}
