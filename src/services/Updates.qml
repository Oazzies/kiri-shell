pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "UpdatesModel.js" as UpdatesModel
import qs.theme

// Updates: pending package updates, for the bar's updates icon and the updates card
// (design/Popups.dc.html). It runs `checkupdates` (pacman-contrib), which syncs a private
// copy of the package databases and never needs root: a minute after start, every
// updates.interval hours, and half a minute after pacman last wrote its log, so the icon
// clears soon after an update. When the count goes up, it posts the card; "Update now" runs
// updates.command (a terminal with an interactive updater), and the shell itself never runs
// sudo. Checks wait while a window is fullscreen. Test sessions point GREIGE_CHECKUPDATES at a fake, so tests never touch the network.
// What the card names is in UpdatesModel.js.
Singleton {
    id: root

    /// How many updates are pending, from the last check that worked.
    readonly property int count: root.pending.length
    /// True while updates are pending: the bar shows its icon.
    readonly property bool available: root.count > 0
    /// Why the last check failed, or "".
    readonly property string problem: root.failure
    /// The card's title, such as "14 updates available".
    readonly property string title: root.count === 1 ? qsTr("1 update available") : qsTr("%1 updates available").arg(root.count)
    /// The card's text, such as "Includes linux-cachyos and mesa. Restart needed after."
    readonly property string details: {
        const names = UpdatesModel.highlights(root.pending, Tokens.updatesCardNames);
        const includes = names.length === 0 ? "" : names.length === 1 ? qsTr("Includes %1.").arg(names[0]) : qsTr("Includes %1 and %2.").arg(names[0]).arg(names[1]);
        return UpdatesModel.needsRestart(root.pending) ? (includes + " " + qsTr("Restart needed after.")).trim() : includes;
    }

    // QML has no private properties; only this file writes these.
    /// Internal: the pending updates, as UpdatesModel.parse gives them. A var: plain objects.
    property var pending: []
    /// Internal: the reason behind `problem`.
    property string failure: ""
    /// Internal: the count the card was last posted for; it's posted again only above it.
    property int announced: 0
    /// Internal: a check was asked for while one ran, or while a window was fullscreen.
    property bool checkAgain: false
    /// Internal: the program run for the check.
    readonly property string program: Quickshell.env("GREIGE_CHECKUPDATES") || "checkupdates"

    /// Checks for updates now. Asked while a check runs, or while a window is fullscreen
    /// (checkupdates downloads and works the disk, which a game shouldn't pay for), it runs
    /// once that's over.
    function check(): void {
        if (checker.running || Notifications.autoQuiet)
            root.checkAgain = true;
        else
            checker.running = true;
    }

    // Runs the check that was held back, if any.
    function checkHeld(): void {
        if (root.checkAgain && !checker.running && !Notifications.autoQuiet) {
            root.checkAgain = false;
            checker.running = true;
        }
    }

    /// Shows the updates card again, as a click on the bar's icon does. It shows even in Do
    /// Not Disturb: the user just asked for it.
    function showCard(): void {
        if (root.available)
            root.post("urgent");
    }

    /// Opens the updater: updates.command, through the dock's launch path.
    function updateNow(): void {
        Apps.launchCommand("greige-updater", qsTr("The updater"), Config.updatesCommand);
    }

    // Posts the card, or updates it in place; `how` as for Notifications.postCard.
    function post(how: string): void {
        Notifications.postCard("updates", root.title, root.details, "updates", [
            {
                "id": "update",
                "label": qsTr("Update now")
            },
            {
                "id": "later",
                "label": qsTr("Later")
            }
        ], id => {
            if (id === "update")
                root.updateNow();
        }, how);
    }

    // Takes in a check's result: the updates found. A card still in the history follows the
    // count without toasting; after a partial update, the next rise is announced again.
    function take(updates: var): void {
        const before = root.count;
        root.pending = updates;
        console.info(Log.updates, updates.length + " updates pending");
        root.announced = Math.min(root.announced, updates.length);
        if (updates.length === 0) {
            Notifications.withdraw("updates");
        } else if (updates.length > root.announced) {
            root.announced = updates.length;
            root.post("toast");
        } else if (updates.length !== before && Notifications.hasCard("updates")) {
            root.post("quiet");
        }
    }

    // Says once why checks fail; the next check that works clears it.
    function fail(reason: string): void {
        if (root.failure !== reason)
            console.warn(Log.updates, "update check failed: " + reason);
        root.failure = reason;
    }

    Process {
        id: checker

        // Through sh, so a missing program is an exit code (127) rather than a start failure.
        command: ["sh", "-c", "command -v \"$1\" >/dev/null || exit 127; exec \"$1\"", "sh", root.program]
        stdout: StdioCollector {
            id: found
        }
        stderr: StdioCollector {
            id: errors
        }
        // checkupdates(8): 0 when updates are available, 2 when there are none, 1 on failure.
        onExited: code => {
            if (code === 0 || code === 2) {
                root.failure = "";
                root.take(code === 0 ? UpdatesModel.parse(found.text) : []);
            } else if (code === 127) {
                root.fail(root.program + " is not installed (pacman-contrib)");
            } else {
                root.fail(errors.text.trim().split("\n").pop() || "exit " + code);
            }
            root.checkHeld();
        }
    }

    Connections {
        function onAutoQuietChanged() {
            root.checkHeld();
        }

        target: Notifications
    }

    Timer {
        interval: Tokens.updatesStartDelay
        running: true
        onTriggered: root.check()
    }

    Timer {
        // Hours to milliseconds.
        interval: Config.updatesInterval * 60 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.check()
    }

    Timer {
        id: recheck

        interval: Tokens.updatesRecheckDelay
        onTriggered: root.check()
    }

    // pacman writes its log on every install, removal and update. Watched, never read.
    FileView {
        path: "/var/log/pacman.log"
        preload: false
        watchChanges: true
        printErrors: false
        onFileChanged: recheck.restart()
    }
}
