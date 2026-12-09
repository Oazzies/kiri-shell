//@ pragma AppId kiri-settings
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.bar
import qs.components
import qs.desktop
import qs.dev
import qs.dock
import qs.idle
import qs.launcher
import qs.lock
import qs.notifications
import qs.popups
import qs.services
import qs.settings
import qs.theme

// shell.qml: Kiri's entry point (`qs -p src`). It creates a desktop, a top bar and a dock
// per screen, and windows follow monitors as they're added and removed. It also starts the
// config service, the lock screen and the IPC entry points for the launcher, the lock and
// popups, creates the Settings window while it's open, puts a click catcher on the other
// screens while a popup is open, and the notification toasts (which start the notification
// server). The AppId pragma names the shell's only ordinary window, Kiri Settings, after
// its desktop entry, so the dock and launcher show it by name. In development,
// KIRI_DEV_GALLERY=1 also opens the controls gallery, and KIRI_DEV_TEST=1 the IPC hooks scripts/test-ui
// drives the shell with.
ShellRoot {
    id: root

    // Touching Config here creates the singleton, so the config loads at start-up rather than
    // on first use. The installed shell doesn't reload itself when its files change
    // (scripts/install restarts it instead): files copied one by one would be read
    // half-installed, and a reload while locked ends the shell (Quickshell 0.3.2, B-034).
    // Development sessions keep reloading on every edit.
    Component.onCompleted: {
        Quickshell.watchFiles = !Session.realSession;
        console.info(Log.shell, "started, config " + Config.path);
        DisplayLayout.start();
        Tray.start();
    }

    // The theme can't read the config itself (services import the theme), so the reduced
    // motion setting reaches the motion tokens from here, live.
    Binding {
        target: Tokens
        property: "reducedMotion"
        value: Config.motionReduced
    }

    // The same for the Kiri or Dusk switch. Using the appearance service here also starts
    // it, so the apps get the shell's theme at the start of each session.
    Binding {
        target: Tokens
        property: "dusk"
        value: Appearance.dusk
    }

    LauncherIpc {}

    LockIpc {}

    // Shows nothing until the lock service locks. Creating it here also starts the lock
    // service, which locks again at once if the shell stopped while locked.
    LockScreen {}

    // The idle veil exists only while the screens are dimmed. Using the idle service here
    // also starts it.
    LazyLoader {
        active: Idle.dimmed

        Scope {
            Variants {
                model: Screens.list

                delegate: Component {
                    IdleDim {}
                }
            }
        }
    }

    ShowDesktopIpc {}

    PopupsIpc {}

    // Using the notification service starts Kiri's notification server.
    Toasts {}

    // Using the audio service starts the shell's PipeWire connection.
    VolumeOsd {}

    // Created only on request, so a normal session never loads the gallery's code.
    LazyLoader {
        active: Quickshell.env("KIRI_DEV_GALLERY") === "1"

        Gallery {}
    }

    // Only for scripts/test-ui, which has no pointer to click with.
    LazyLoader {
        active: Quickshell.env("KIRI_DEV_TEST") === "1"

        TestIpc {}
    }

    Variants {
        model: Screens.list

        delegate: Component {
            Desktop {}
        }
    }

    // The bar and dock show on the main screen only; the others are wallpaper and windows.
    // When the main screen changes (unplugged, or screens.main edited), they move to the new
    // one.
    Variants {
        model: Screens.main ? [Screens.main] : []

        delegate: Component {
            Bar {}
        }
    }

    Variants {
        model: Screens.main ? [Screens.main] : []

        delegate: Component {
            Dock {}
        }
    }

    // Bar popups, each created only while open or closing.
    LazyLoader {
        active: Popups.loaded("calendar")

        CalendarPopup {}
    }

    LazyLoader {
        active: Popups.loaded("quicksettings")

        QuickSettings {}
    }

    LazyLoader {
        active: Popups.loaded("clipboard")

        ClipboardPopup {}
    }

    LazyLoader {
        active: Popups.loaded("launcher")

        LauncherPopup {}
    }

    // The Settings window, created only while open. Touching Settings here creates the
    // service, so its IPC target exists from the start.
    LazyLoader {
        active: Settings.shown
        SettingsWindow {}
    }
    // Touching ScreenShare here creates it, so its IPC target exists from the start.
    LazyLoader {
        active: ScreenShare.loaded

        SharePicker {}
    }

    // While a popup is open, every other screen gets a click catcher, so a click anywhere
    // closes it. Created after the bars and docks, so it stacks above them on its layer.
    Variants {
        model: Screens.list

        delegate: Component {
            LazyLoader {
                id: catcher

                required property ShellScreen modelData

                active: Popups.current !== "" && Popups.screen?.name !== catcher.modelData.name

                ClickCatcher {
                    screen: catcher.modelData
                }
            }
        }
    }
}
