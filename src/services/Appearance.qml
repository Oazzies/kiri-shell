pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Appearance: the colour theme, Kiri (the design's) or Dusk (dark). The switch is kept in
// the state file (ShellState.dusk). The shell's own colours follow it at once, through
// Tokens.dusk (bound in shell.qml, which also starts this service); the apps Kiri themes (KDE, GTK, libadwaita, Ghostty, window borders) follow
// through kiri-appearance, which the install names in KIRI_APPEARANCE. That runs when the
// switch changes, and once when the state has been read at start, since a session that
// started from the other theme's settings (Plasma's, a reinstall) needs them switched back.
// Without KIRI_APPEARANCE (development and test sessions) only the shell switches.
Singleton {
    id: root

    /// True while the Dusk theme shows.
    readonly property bool dusk: ShellState.dusk
    /// The colour theme the apps should show: "Kiri" or "Dusk", as kiri-appearance names it.
    readonly property string theme: root.dusk ? "Dusk" : "Kiri"
    /// The command that switches the apps' theme, or "" in a session without one.
    readonly property string command: Quickshell.env("KIRI_APPEARANCE") ?? ""
    /// Internal: the theme the apps were last switched to ("" before the first run).
    property string applied: ""

    /// Switches between Dusk (true) and Kiri (false), and remembers it.
    function setDusk(on: bool): void {
        ShellState.setDusk(on);
    }

    // Switches the apps to `theme` once the state is known, one run at a time: a switch made
    // while a run is going waits for it, then runs if the theme still differs.
    function sync(): void {
        if (!ShellState.loaded || runner.running || root.command === "" || root.applied === root.theme)
            return;
        runner.target = root.theme;
        runner.command = [root.command, root.theme];
        runner.running = true;
    }

    Component.onCompleted: {
        if (root.command === "")
            console.info(Log.appearance, "no KIRI_APPEARANCE; apps keep their theme in this session");
        root.sync();
    }
    onThemeChanged: {
        console.info(Log.appearance, "theme " + root.theme);
        root.sync();
    }

    Connections {
        function onLoadedChanged() {
            root.sync();
        }

        target: ShellState
    }

    Process {
        id: runner

        /// The theme this run switches to.
        property string target: ""

        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            // Marked applied even on failure, so a broken setting isn't retried on every
            // change; switching again retries.
            root.applied = runner.target;
            if (code === 0) {
                console.info(Log.appearance, "apps switched to " + runner.target);
            } else {
                const reason = code === 127 ? "kiri-appearance is missing" : (errors.text.trim().split("\n").pop() || "kiri-appearance exited (" + code + ")");
                console.warn(Log.appearance, "apps not fully switched to " + runner.target + ": " + reason);
                Notifications.post(qsTr("Some apps didn't switch to %1").arg(runner.target), reason, "display");
            }
            root.sync();
        }
    }
}
