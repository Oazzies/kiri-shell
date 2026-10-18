import QtQuick
import Quickshell
import qs.bar
import qs.launcher
import qs.services

// shell.qml: Greige's entry point (`qs -p src`). It creates one top bar per screen, and
// windows follow monitors as they're added and removed. It also starts the config service
// and the launcher's IPC entry point.
ShellRoot {
    id: root

    // Touching Config here creates the singleton, so the config loads at start-up rather than
    // on first use.
    Component.onCompleted: console.info(Log.shell, "started, config " + Config.path)

    LauncherIpc {}

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Bar {}
        }
    }
}
