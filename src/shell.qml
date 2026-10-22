import QtQuick
import Quickshell
import qs.bar
import qs.desktop
import qs.dev
import qs.dock
import qs.launcher
import qs.services

// shell.qml: Greige's entry point (`qs -p src`). It creates a desktop, a top bar and a dock
// per screen, and windows follow monitors as they're added and removed. It also starts the config service
// and the launcher's IPC entry point. In development, GREIGE_DEV_GALLERY=1 also opens the
// controls gallery, and GREIGE_DEV_TEST=1 the IPC hooks scripts/test-ui drives the shell with.
ShellRoot {
    id: root

    // Touching Config here creates the singleton, so the config loads at start-up rather than
    // on first use.
    Component.onCompleted: console.info(Log.shell, "started, config " + Config.path)

    LauncherIpc {}

    ShowDesktopIpc {}

    // Created only on request, so a normal session never loads the gallery's code.
    LazyLoader {
        active: Quickshell.env("GREIGE_DEV_GALLERY") === "1"

        Gallery {}
    }

    // Only for scripts/test-ui, which has no pointer to click with.
    LazyLoader {
        active: Quickshell.env("GREIGE_DEV_TEST") === "1"

        TestIpc {}
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Desktop {}
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Bar {}
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Dock {}
        }
    }
}
