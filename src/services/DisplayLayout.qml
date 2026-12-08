pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// DisplayLayout: keeps the screen arrangement across logins by itself (Phase 10b). labwc
// forgets it; kanshi applies a layout scripts/kiri-displays saved (Phase 9). This saves it
// whenever the user changes it: when wdisplays closes (which also catches a new refresh
// rate, which the shell can't see), and a few seconds after the screens' positions, sizes or
// scales change without wdisplays (wlr-randr). Nothing is saved while wdisplays is open: a
// save reloads kanshi, which would put back the layout it saved over the next change.
// Changes right after the shell starts or a screen is plugged in or out, without wdisplays
// open, are kanshi's or labwc's, not the user's, and aren't saved, so a default arrangement
// never replaces the saved one. Nothing runs while the screens stay as they are.
Singleton {
    id: root

    /// The layout keeper: KIRI_DISPLAYS (a fake that only records in test and development
    /// sessions), else, in the real session, the installed kiri-displays next to the shell;
    /// "" elsewhere, and then nothing is saved.
    readonly property string command: root.resolveCommand()
    /// True while layouts are saved automatically in this session.
    readonly property bool enabled: root.command !== ""
    /// The screens' arrangement: each screen's name, position, size and scale.
    readonly property string arrangement: JSON.stringify(Screens.list.map(s => [s.name, s.x, s.y, s.width, s.height, s.devicePixelRatio]).sort())
    /// The connected screens' names: a change is a screen plugged in or out.
    readonly property string names: JSON.stringify(Screens.list.map(s => s.name).sort())
    /// True while wdisplays (the screen arranging app) is open.
    readonly property bool arranging: Windows.toplevels.some(t => (t.appId ?? "").toLowerCase().includes("wdisplays"))
    /// Internal: true once a failed save was shown, so it's shown once a session.
    property bool warned: false

    /// Logs whether layouts are kept in this session (shell.qml calls it at start-up, which
    /// also creates this service, and the watching with it).
    function start(): void {
        console.info(Log.displays, root.enabled ? "the screen arrangement is saved when it changes" : "the screen arrangement isn't saved in this session");
    }

    /// Returns the layout keeper's path, or "" (see `command`).
    function resolveCommand(): string {
        const override = Quickshell.env("KIRI_DISPLAYS") ?? "";
        if (override !== "")
            return override;
        // The installed layout: shell/ and scripts/ side by side (scripts/install and
        // packaging both). Only the real session: a nested one must never save its
        // made-up screens over the user's layout.
        return Session.realSession ? Quickshell.shellDir + "/../scripts/kiri-displays" : "";
    }

    // Saves after the arrangement has settled. `byUser`: wdisplays just closed, so it's the
    // user's arrangement whatever the guard says.
    function changed(byUser: bool): void {
        if (root.enabled && !root.arranging && (byUser || !guard.running) && Screens.list.length > 0)
            settle.restart();
    }

    onArrangementChanged: root.changed(false)
    onArrangingChanged: {
        if (root.arranging)
            settle.stop();
        else
            root.changed(true);
    }
    onNamesChanged: {
        // A screen switched on or off in wdisplays is the user's; saved when it closes.
        if (root.arranging)
            return;
        settle.stop();
        guard.restart();
    }

    // Running from the start and after a screen is plugged in or out (see the header).
    Timer {
        id: guard

        interval: Tokens.displaySaveGuard
        running: true
    }

    Timer {
        id: settle

        interval: Tokens.displaySaveDelay
        onTriggered: {
            if (saver.running) {
                settle.restart();
                return;
            }
            console.info(Log.displays, "the screen arrangement changed; saving it");
            saver.running = true;
        }
    }

    Process {
        id: saver

        command: ["sh", "-c", "[ -x \"$1\" ] || exit 127; exec \"$@\"", "sh", root.command, "save", "--auto"]
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (code === 0)
                return;
            const reason = code === 127 ? "kiri-displays can't start (" + root.command + ")" : (errors.text.trim().split("\n").pop() || "kiri-displays exited (" + code + ")");
            console.warn(Log.displays, "the screen arrangement wasn't saved: " + reason);
            if (root.warned)
                return;
            root.warned = true;
            Notifications.post(qsTr("Display layout not saved"), reason, "display");
        }
    }
}
