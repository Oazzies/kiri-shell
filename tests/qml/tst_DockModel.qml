// Unit tests for src/services/DockModel.js: building the dock list and what a click does.
import QtQuick
import QtTest
import "../../src/services/DockModel.js" as DockModel

TestCase {
    function keys(items) {
        return items.map(i => i.key);
    }

    function test_windowKey() {
        compare(DockModel.windowKey("firefox", "firefox"), "firefox");
        compare(DockModel.windowKey("", "SomeGame"), "window:somegame");
        compare(DockModel.windowKey(null, undefined), "window:");
    }

    function test_pinnedOnly() {
        const items = DockModel.build([
            {
                "app": "a",
                "icon": "files"
            },
            {
                "app": "b"
            }
        ], []);
        compare(keys(items), ["a", "b"]);
        compare(items[0].icon, "files");
        compare(items[1].icon, null);
        verify(items[0].pinned);
        compare(items[0].windows.length, 0);
    }

    function test_runningPinnedStaysInItsSlot() {
        const items = DockModel.build([
            {
                "app": "a"
            },
            {
                "app": "b"
            }
        ], [
            {
                "key": "b",
                "ref": "w1"
            }
        ]);
        compare(keys(items), ["a", "b"]);
        compare(items[1].windows, ["w1"]);
    }

    function test_unpinnedFollowInOpenOrder() {
        const items = DockModel.build([
            {
                "app": "a"
            }
        ], [
            {
                "key": "x",
                "ref": "w1"
            },
            {
                "key": "window:game",
                "ref": "w2"
            },
            {
                "key": "x",
                "ref": "w3"
            },
            {
                "key": "a",
                "ref": "w4"
            }
        ]);
        compare(keys(items), ["a", "x", "window:game"]);
        compare(items[1].windows, ["w1", "w3"]);
        verify(!items[1].pinned);
        compare(items[1].app, "x");
        compare(items[2].app, "");
        compare(items[0].windows, ["w4"]);
    }

    function test_duplicatePinsAreMerged() {
        compare(keys(DockModel.build([
            {
                "app": "a"
            },
            {
                "app": "a"
            }
        ], [])), ["a"]);
    }

    function test_clickAction_data() {
        return [
            {
                "tag": "not running",
                "count": 0,
                "active": -1,
                "action": "launch",
                "index": -1
            },
            {
                "tag": "one, not focused",
                "count": 1,
                "active": -1,
                "action": "activate",
                "index": 0
            },
            {
                "tag": "one, focused",
                "count": 1,
                "active": 0,
                "action": "minimize",
                "index": 0
            },
            {
                "tag": "several, none focused",
                "count": 3,
                "active": -1,
                "action": "activate",
                "index": 0
            },
            {
                "tag": "several, first focused",
                "count": 3,
                "active": 0,
                "action": "activate",
                "index": 1
            },
            {
                "tag": "several, last focused wraps",
                "count": 3,
                "active": 2,
                "action": "activate",
                "index": 0
            },
            {
                "tag": "stale focus index",
                "count": 2,
                "active": 5,
                "action": "activate",
                "index": 0
            }
        ];
    }

    function test_clickAction(data) {
        const r = DockModel.clickAction(data.count, data.active);
        compare(r.action, data.action);
        compare(r.index, data.index);
    }

    name: "DockModel"
}
