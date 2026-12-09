pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config/ConfigSchema.js" as Schema

// Settings: the Kiri Settings window's state and what its pages change (Phase 11b). It
// knows whether the window is open and which page it shows, answers the `settings` IPC
// target (keybinds, the launcher's desktop entry, tests), writes a page's change to the
// config file through Config (one key at a time, ADR 0011) with a toast when that can't be
// done, and finds the system tools the pages hand over to (Wi-Fi networks, pairing, sound
// devices), which Kiri doesn't manage itself.
Singleton {
    id: root

    /// The pages in the window's order, each { id, title }.
    readonly property var pages: [
        {
            "id": "network",
            "title": qsTr("Network")
        },
        {
            "id": "bluetooth",
            "title": qsTr("Bluetooth")
        },
        {
            "id": "sound",
            "title": qsTr("Sound")
        },
        {
            "id": "displays",
            "title": qsTr("Displays")
        },
        {
            "id": "appearance",
            "title": qsTr("Appearance")
        },
        {
            "id": "bar",
            "title": qsTr("Bar")
        },
        {
            "id": "notifications",
            "title": qsTr("Notifications")
        },
        {
            "id": "idle",
            "title": qsTr("Idle and lock")
        },
        {
            "id": "clipboard",
            "title": qsTr("Clipboard")
        },
        {
            "id": "updates",
            "title": qsTr("Updates")
        },
        {
            "id": "about",
            "title": qsTr("About")
        }
    ]
    /// Whether the window is open.
    readonly property bool shown: root.opened
    /// The id of the page shown (one of `pages`).
    readonly property string page: root.current
    /// Internal: whether the window is open.
    property bool opened: false
    /// Internal: the page shown.
    property string current: "network"
    /// The system tools a page can open, by kind: desktop entry IDs, the first installed one
    /// wins. KDE's settings modules first, as the owner's machine has Plasma installed.
    readonly property var toolIds: ({
            "network": ["kcm_networkmanagement", "nm-connection-editor"],
            "bluetooth": ["kcm_bluetooth", "blueman-manager"],
            "sound": ["org.pulseaudio.pavucontrol", "com.saivert.pwvucontrol", "kcm_pulseaudio"]
        })

    /// The window's app ID, as shell.qml's AppId pragma sets it for the shell's windows.
    readonly property string appId: Quickshell.appId
    /// The window's title.
    readonly property string windowTitle: qsTr("Kiri Settings")
    /// The open window's toplevel as labwc lists it, or null. By title too: every window of
    /// the shell has its app ID (the dev gallery's as well).
    readonly property var toplevel: root.opened ? Windows.toplevels.find(t => t.appId === root.appId && t.title === root.windowTitle) ?? null : null

    /// Opens the window on page `page` ("" for the page it last showed), or brings it forward.
    function open(page: string): void {
        if (page !== "" && root.pages.some(p => p.id === page))
            root.current = page;
        else if (page !== "")
            console.warn(Log.settings, "no settings page '" + page + "'; showing " + root.current);
        // The window opens from popups (quick settings, menus, the launcher): they close.
        Popups.close();
        if (!root.opened) {
            console.info(Log.settings, "opened on " + root.current);
            root.opened = true;
        } else if (root.toplevel) {
            // Opened again: bring the window forward, from behind others or the dock.
            Windows.activate(root.toplevel);
        }
    }

    /// Closes the window.
    function close(): void {
        root.opened = false;
    }

    /// Shows page `page` in the open window.
    function choose(page: string): void {
        if (root.pages.some(p => p.id === page))
            root.current = page;
    }

    /// Returns config key `key`'s default (config/ConfigSchema.js).
    function fallback(key: string): var {
        return Schema.SCHEMA[key]?.fallback;
    }

    /// Sets config key `key` to `value` (Config.set) and tells the user if it can't be saved.
    /// Returns whether it was.
    function change(key: string, value: var): bool {
        return root.report(Config.set(key, value));
    }

    /// Removes config key `key`, so its default applies, and tells the user if it can't.
    function reset(key: string): bool {
        return root.report(Config.reset(key));
    }

    /// Internal: shows a toast for a refused change; returns whether there was none.
    function report(reason: string): bool {
        if (reason === "")
            return true;
        Notifications.post(qsTr("Setting not saved"), qsTr("The config file %1 %2. Fix it, then try again.").arg(Config.path).arg(reason), "alerts");
        return false;
    }

    /// Returns the installed system tool for `kind` ("network", "bluetooth", "sound") as
    /// { id, name }, or null.
    function tool(kind: string): var {
        for (const id of root.toolIds[kind] ?? []) {
            const e = Apps.entry(id);
            if (e)
                return {
                    "id": id,
                    "name": e.name
                };
        }
        return null;
    }

    /// Starts the system tool for `kind`, as the dock starts an app.
    function openTool(kind: string): void {
        const found = root.tool(kind);
        if (found)
            Apps.launch(found.id);
    }

    Connections {
        function onRefused(reason: string): void {
            root.report(reason);
        }

        target: Config
    }

    IpcHandler {
        target: "settings"

        /// Opens the window on the page it last showed, or brings it forward. Not "show":
        /// `qs ipc call TARGET show` lists a target's functions instead of calling one.
        function present(): void {
            root.open("");
        }

        /// Opens the window on page `page` (network, bluetooth, sound, displays, appearance,
        /// bar, notifications, idle, clipboard, updates, about).
        function open(page: string): void {
            root.open(page);
        }

        /// Closes the window.
        function close(): void {
            root.close();
        }
    }
}
