pragma Singleton

import QtQml
import Quickshell

// Log: the Qt logging categories for every Greige feature, named `greige.<feature>`.
// Use them as `console.info(Log.bar, "message")`. Debug output is off by default. Turn it on
// with QT_LOGGING_RULES (for example "greige.*.debug=true"), never by editing code.
// Never log clipboard contents, notification bodies or passwords.
Singleton {
    id: root

    /// Shell lifecycle: start-up, reloads, screens.
    readonly property LoggingCategory shell: LoggingCategory {
        name: "greige.shell"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The top bar.
    readonly property LoggingCategory bar: LoggingCategory {
        name: "greige.bar"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The launcher and its Super-key route.
    readonly property LoggingCategory launcher: LoggingCategory {
        name: "greige.launcher"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The config service: loading, validation, reloads.
    readonly property LoggingCategory config: LoggingCategory {
        name: "greige.services.config"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The desktop: wallpaper, sun and big clock.
    readonly property LoggingCategory desktop: LoggingCategory {
        name: "greige.desktop"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The shell's state file (Do Not Disturb, night light).
    readonly property LoggingCategory state: LoggingCategory {
        name: "greige.services.state"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The sound output (PipeWire).
    readonly property LoggingCategory audio: LoggingCategory {
        name: "greige.services.audio"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The network connection (NetworkManager).
    readonly property LoggingCategory network: LoggingCategory {
        name: "greige.services.network"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Bluetooth (BlueZ).
    readonly property LoggingCategory bluetooth: LoggingCategory {
        name: "greige.services.bluetooth"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The power profile and battery.
    readonly property LoggingCategory power: LoggingCategory {
        name: "greige.services.power"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Monitor brightness over DDC/CI.
    readonly property LoggingCategory brightness: LoggingCategory {
        name: "greige.services.brightness"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The night light (wlsunset).
    readonly property LoggingCategory nightLight: LoggingCategory {
        name: "greige.services.nightlight"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The clipboard history. Never what was copied: only that the watcher started, stopped
    /// or failed, and that the history was cleared.
    readonly property LoggingCategory clipboard: LoggingCategory {
        name: "greige.services.clipboard"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The update check.
    readonly property LoggingCategory updates: LoggingCategory {
        name: "greige.services.updates"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The system tray. Only counts, never what an app's menu says.
    readonly property LoggingCategory tray: LoggingCategory {
        name: "greige.services.tray"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The screen-share picker. Screen names and outcomes only.
    readonly property LoggingCategory share: LoggingCategory {
        name: "greige.services.share"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The bar's network traffic figures.
    readonly property LoggingCategory traffic: LoggingCategory {
        name: "greige.services.traffic"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Logging out and powering off.
    readonly property LoggingCategory session: LoggingCategory {
        name: "greige.services.session"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The notification server. Only counts and app names are logged, never what a
    /// notification says.
    readonly property LoggingCategory notifications: LoggingCategory {
        name: "greige.services.notifications"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The popups: which one is open, and on which screen.
    readonly property LoggingCategory popups: LoggingCategory {
        name: "greige.popups"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The shared controls in components/.
    readonly property LoggingCategory components: LoggingCategory {
        name: "greige.components"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The dock.
    readonly property LoggingCategory dock: LoggingCategory {
        name: "greige.dock"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The apps service: desktop entries and launching.
    readonly property LoggingCategory apps: LoggingCategory {
        name: "greige.services.apps"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The fonts service: whether the design's fonts are installed.
    readonly property LoggingCategory fonts: LoggingCategory {
        name: "greige.services.fonts"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The windows service: open windows, focus, show desktop.
    readonly property LoggingCategory windows: LoggingCategory {
        name: "greige.services.windows"
        defaultLogLevel: LoggingCategory.Info
    }
}
