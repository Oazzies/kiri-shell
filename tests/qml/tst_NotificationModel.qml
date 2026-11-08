// Unit tests for src/services/NotificationModel.js: relative times, toast durations, Do Not
// Disturb, the history cap and grouping.
import QtQuick
import QtTest
import "../../src/services/NotificationModel.js" as NotificationModel

TestCase {
    // Sunday 6 December 2026, 15:12, the moment the design draws.
    readonly property date now: new Date(2026, 11, 6, 15, 12, 30)

    function ago(ms) {
        return new Date(now.getTime() - ms);
    }

    function test_relativeTimeMinutes() {
        const en = Qt.locale("en_US");
        compare(NotificationModel.relativeTime(ago(5 * 1000), now, en), "now");
        compare(NotificationModel.relativeTime(ago(2 * 60 * 1000), now, en), "2 min");
        compare(NotificationModel.relativeTime(ago(18 * 60 * 1000 + 59 * 1000), now, en), "18 min");
        compare(NotificationModel.relativeTime(ago(59 * 60 * 1000), now, en), "59 min");
    }

    function test_relativeTimeHoursSameDay() {
        compare(NotificationModel.relativeTime(ago(3 * 3600 * 1000), now, Qt.locale("en_US")), "3 h");
    }

    function test_relativeTimeYesterdayByCalendar() {
        // 23:50 the day before is "yesterday", although under a day ago.
        const late = new Date(2026, 11, 5, 23, 50);
        compare(NotificationModel.relativeTime(late, now, Qt.locale("en_US")), "yesterday");
        // Under an hour ago counts in minutes, even across midnight: at 00:01, 23:50 is
        // "11 min", not "yesterday".
        const justAfterMidnight = new Date(2026, 11, 6, 0, 1);
        compare(NotificationModel.relativeTime(late, justAfterMidnight, Qt.locale("en_US")), "11 min");
    }

    function test_relativeTimeOlderUsesTheLocale() {
        const older = new Date(2026, 11, 2, 9, 0);
        compare(NotificationModel.relativeTime(older, now, Qt.locale("en_US")), "2 Dec");
        compare(NotificationModel.relativeTime(older, now, Qt.locale("nl_NL")), "2 dec");
    }

    function test_toastDuration() {
        compare(NotificationModel.toastDuration(-1, false, 5000), 5000, "server decides");
        compare(NotificationModel.toastDuration(3000, false, 5000), 3000, "sender's timeout");
        compare(NotificationModel.toastDuration(0, false, 5000), 0, "never expires");
        compare(NotificationModel.toastDuration(3000, true, 5000), 0, "critical stays");
    }

    function test_arrival() {
        compare(NotificationModel.arrival(false, false, false), "show");
        compare(NotificationModel.arrival(false, true, false), "history", "manual DND");
        compare(NotificationModel.arrival(true, true, false), "show", "critical through manual DND");
        compare(NotificationModel.arrival(true, false, true), "hold", "fullscreen holds critical too");
        compare(NotificationModel.arrival(false, true, true), "hold", "fullscreen wins");
    }

    function test_releaseKeepsTheNewest() {
        compare(NotificationModel.release([1, 2, 3, 4, 5], 3), [3, 4, 5]);
        compare(NotificationModel.release([1], 3), [1]);
        compare(NotificationModel.release([], 3), []);
    }

    function test_capHistory() {
        const r = NotificationModel.capHistory([5, 4, 3, 2, 1], 3);
        compare(r.kept, [5, 4, 3]);
        compare(r.dropped, [2, 1]);
        compare(NotificationModel.capHistory([1], 3).dropped, []);
    }

    function test_groupByAppNewestFirst() {
        const groups = NotificationModel.group([
            {
                "id": 5,
                "appName": "Firefox"
            },
            {
                "id": 4,
                "appName": "Steam"
            },
            {
                "id": 3,
                "appName": "Firefox"
            },
            {
                "id": 2
            }
        ], e => e.appName);
        compare(groups.map(g => g.appName), ["Firefox", "Steam", ""]);
        compare(groups[0].entries.map(e => e.id), [5, 3]);
        compare(groups[2].entries.map(e => e.id), [2]);
    }

    readonly property var pinned: [
        {
            "app": "org.kde.kwrite",
            "icon": "notes"
        },
        {
            "app": "firefox",
            "icon": "browser"
        },
        {
            "app": "steam",
            "icon": null
        }
    ]

    function test_slotIconByDesktopEntry() {
        compare(NotificationModel.slotIcon(pinned, "org.kde.kwrite", ""), "notes");
        compare(NotificationModel.slotIcon(pinned, "firefox", "Mozilla Firefox"), "browser");
    }

    function test_slotIconByAppName() {
        compare(NotificationModel.slotIcon(pinned, "", "KWrite"), "notes");
        compare(NotificationModel.slotIcon(pinned, undefined, "Firefox"), "browser");
    }

    function test_fileQuietly() {
        verify(NotificationModel.fileQuietly("Cachy-Update", "cachy-update_updates-available"));
        verify(NotificationModel.fileQuietly("Cachy-Update", "cachy-update_updates-available-light-cb"));
        verify(!NotificationModel.fileQuietly("Cachy-Update", "cachy-update_reboot"), "its other notices still toast");
        verify(!NotificationModel.fileQuietly("Firefox", "cachy-update_updates-available"));
        verify(!NotificationModel.fileQuietly("Cachy-Update", ""));
    }

    function test_slotIconNone() {
        compare(NotificationModel.slotIcon(pinned, "", "Discord"), "", "not pinned");
        compare(NotificationModel.slotIcon(pinned, "steam", "Steam"), "", "pinned without a Greige icon");
        compare(NotificationModel.slotIcon(pinned, "", ""), "", "nothing to match");
    }

    name: "NotificationModel"
}
