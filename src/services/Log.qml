pragma Singleton

import QtQml
import Quickshell

// Log: the Qt logging categories for every Kiri feature, named `kiri.<feature>`.
// Use them as `console.info(Log.bar, "message")`. Debug output is off by default. Turn it on
// with QT_LOGGING_RULES (for example "kiri.*.debug=true"), never by editing code.
// Never log clipboard contents, notification bodies or passwords.
Singleton {
    id: root

    /// Shell lifecycle: start-up, reloads, screens.
    readonly property LoggingCategory shell: LoggingCategory {
        name: "kiri.shell"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Keeping the display layout: automatic saves of the screen arrangement.
    readonly property LoggingCategory displays: LoggingCategory {
        name: "kiri.services.displays"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The top bar.
    readonly property LoggingCategory bar: LoggingCategory {
        name: "kiri.bar"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The lock screen: locking, unlocking (never the password), relocking after a restart.
    readonly property LoggingCategory lock: LoggingCategory {
        name: "kiri.lock"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Idle: dimming, locking and suspending after a time without input, and what holds it off.
    readonly property LoggingCategory idle: LoggingCategory {
        name: "kiri.idle"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The launcher and its Super-key route.
    readonly property LoggingCategory launcher: LoggingCategory {
        name: "kiri.launcher"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The Settings window: opening, pages, the system tools it opens.
    readonly property LoggingCategory settings: LoggingCategory {
        name: "kiri.settings"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The config service: loading, validation, reloads.
    readonly property LoggingCategory config: LoggingCategory {
        name: "kiri.services.config"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The desktop: wallpaper, sun and big clock.
    readonly property LoggingCategory desktop: LoggingCategory {
        name: "kiri.desktop"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The shell's state file (Do Not Disturb, night light).
    readonly property LoggingCategory state: LoggingCategory {
        name: "kiri.services.state"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The sound output (PipeWire).
    readonly property LoggingCategory audio: LoggingCategory {
        name: "kiri.services.audio"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The network connection (NetworkManager).
    readonly property LoggingCategory network: LoggingCategory {
        name: "kiri.services.network"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Bluetooth (BlueZ).
    readonly property LoggingCategory bluetooth: LoggingCategory {
        name: "kiri.services.bluetooth"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The power profile and battery.
    readonly property LoggingCategory power: LoggingCategory {
        name: "kiri.services.power"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Monitor brightness over DDC/CI.
    readonly property LoggingCategory brightness: LoggingCategory {
        name: "kiri.services.brightness"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The colour theme: Kiri or Dusk, in the shell and the apps (kiri-appearance).
    readonly property LoggingCategory appearance: LoggingCategory {
        name: "kiri.services.appearance"
        defaultLogLevel: LoggingCategory.Info
    }

    /// App icons in Kiri's style (kiri-icons).
    readonly property LoggingCategory icons: LoggingCategory {
        name: "kiri.services.icons"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The night light (wlsunset).
    readonly property LoggingCategory nightLight: LoggingCategory {
        name: "kiri.services.nightlight"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The clipboard history. Never what was copied: only that the watcher started, stopped
    /// or failed, and that the history was cleared.
    readonly property LoggingCategory clipboard: LoggingCategory {
        name: "kiri.services.clipboard"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The update check.
    readonly property LoggingCategory updates: LoggingCategory {
        name: "kiri.services.updates"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The system tray. Only counts, never what an app's menu says.
    readonly property LoggingCategory tray: LoggingCategory {
        name: "kiri.services.tray"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The screen-share picker. Screen names and outcomes only.
    readonly property LoggingCategory share: LoggingCategory {
        name: "kiri.services.share"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The bar's network traffic figures.
    readonly property LoggingCategory traffic: LoggingCategory {
        name: "kiri.services.traffic"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The bar's system metrics: CPU, memory, GPU and storage.
    readonly property LoggingCategory stats: LoggingCategory {
        name: "kiri.services.stats"
        defaultLogLevel: LoggingCategory.Info
    }

    /// Logging out and powering off.
    readonly property LoggingCategory session: LoggingCategory {
        name: "kiri.services.session"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The notification server. Only counts and app names are logged, never what a
    /// notification says.
    readonly property LoggingCategory notifications: LoggingCategory {
        name: "kiri.services.notifications"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The popups: which one is open, and on which screen.
    readonly property LoggingCategory popups: LoggingCategory {
        name: "kiri.popups"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The shared controls in components/.
    readonly property LoggingCategory components: LoggingCategory {
        name: "kiri.components"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The dock.
    readonly property LoggingCategory dock: LoggingCategory {
        name: "kiri.dock"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The apps service: desktop entries and launching.
    readonly property LoggingCategory apps: LoggingCategory {
        name: "kiri.services.apps"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The fonts service: whether the design's fonts are installed.
    readonly property LoggingCategory fonts: LoggingCategory {
        name: "kiri.services.fonts"
        defaultLogLevel: LoggingCategory.Info
    }

    /// The windows service: open windows, focus, show desktop.
    readonly property LoggingCategory windows: LoggingCategory {
        name: "kiri.services.windows"
        defaultLogLevel: LoggingCategory.Info
    }
}
