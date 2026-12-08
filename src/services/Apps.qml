pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "DockModel.js" as DockModel

// Apps: installed apps (desktop entries), the dock's list of apps, and launching. It matches
// each open window to its desktop entry and builds the dock list from the pinned apps (kept
// in the state file, ShellState.pinnedApps) plus every app with an open window (logic in
// DockModel.js). Nothing is pinned until the user pins it from the dock's menu.
//
// Launching: in the real session (KIRI_APP_LAUNCHER=uwsm, set by the installed labwc
// environment file) apps start through `uwsm app -t service`, so each runs in its own
// systemd unit and a shell restart can't take them down (ADR 0006, B-011). A service rather
// than uwsm's default scope, because with a scope the uwsm process becomes the app and would
// stay the shell's child. In the nested dev session there is no uwsm session, and apps start
// detached through Quickshell.
Singleton {
    id: root

    /// True when apps are launched through uwsm (the real session).
    readonly property bool viaUwsm: Quickshell.env("KIRI_APP_LAUNCHER") === "uwsm"
    /// The pinned apps that are installed, in order, as their desktop entry IDs.
    property list<string> pinned: []
    /// The dock's items: a list of { key, app, pinned, windows } (see DockModel.build).
    readonly property var dockItems: DockModel.build(root.pinned, Windows.toplevels.map(t => ({
                "key": root.keyFor(t.appId),
                "ref": t
            })))
    /// The dock items' keys, in order: the dock's model. A var because ScriptModel takes a
    /// plain JS array of strings.
    readonly property var dockKeys: root.dockItems.map(item => item.key)
    /// The dock items by key, so each dock button can look up its live data.
    readonly property var dockByKey: {
        const map = {};
        for (const item of root.dockItems)
            map[item.key] = item;
        return map;
    }

    /// Pinned app IDs already reported as not installed, so each is logged once.
    property var reportedMissing: ({})
    /// Internal: the toast names of commands started by launchCommand, { app: name }. A var:
    /// a plain object.
    property var commandNames: ({})

    /// Returns the desktop entry for a window's app ID, or null if none matches.
    function entryForAppId(appId: string): DesktopEntry {
        if (!appId)
            return null;
        return DesktopEntries.byId(appId) ?? DesktopEntries.heuristicLookup(appId);
    }

    /// Returns the dock key for a window's app ID: its desktop entry ID if it has one.
    function keyFor(appId: string): string {
        return DockModel.windowKey(root.entryForAppId(appId)?.id ?? "", appId);
    }

    /// Returns the desktop entry with this ID, or null.
    function entry(app: string): DesktopEntry {
        return app ? DesktopEntries.byId(app) : null;
    }

    /// Does what a left click on the dock item `key` means right now, the way Windows'
    /// taskbar does (DockModel.clickAction): start the app, bring a window up, minimise it,
    /// or step to the app's next window.
    function clickDockItem(key: string) {
        const item = root.dockByKey[key];
        if (!item)
            return;
        const decision = DockModel.clickAction(item.windows.length, item.windows.indexOf(Windows.active));
        if (decision.action === "launch")
            root.launch(item.app);
        else if (decision.action === "minimize")
            Windows.minimize(item.windows[decision.index]);
        else
            Windows.activate(item.windows[decision.index]);
    }

    /// Re-reads which pinned apps are installed. Runs on start-up, when the pins change and
    /// when the installed apps change. A pinned app that isn't installed stays in the state
    /// file, hidden, so it comes back if the app is installed again.
    function refreshPinned() {
        // Quickshell scans desktop entries asynchronously after start-up; until the first scan
        // lands, every app looks missing, so nothing is reported yet.
        const scanned = DesktopEntries.applications.values.length > 0;
        const kept = [];
        for (const app of ShellState.pinnedApps) {
            const e = DesktopEntries.byId(app);
            if (e) {
                // byId also matches another spelling (such as "alacritty" for
                // "Alacritty"), but windows are matched to the entry's own ID, so the dock
                // keys on that, once.
                if (kept.indexOf(e.id) < 0)
                    kept.push(e.id);
                continue;
            }
            if (scanned && !root.reportedMissing[app]) {
                root.reportedMissing[app] = true;
                console.warn(Log.apps, "pinned app '" + app + "' is not installed; hidden from the dock");
            }
        }
        root.pinned = kept;
    }

    /// Whether the app with desktop entry ID `app` is pinned to the dock.
    function isPinned(app: string): bool {
        return root.pinned.indexOf(app) >= 0;
    }

    /// Pins the app with desktop entry ID `app` to the end of the dock's pinned apps.
    function pin(app: string): void {
        if (!root.entry(app) || root.isPinned(app))
            return;
        // The state file keeps at most this many, so another would be dropped unseen. Pins of
        // apps that are gone count too: they come back if the app is installed again.
        if (ShellState.pinnedApps.length >= ShellState.pinnedLimit) {
            console.info(Log.apps, "not pinned " + app + ": the dock is full");
            Notifications.post(qsTr("%1 wasn't pinned").arg(root.entry(app).name), qsTr("The dock holds %1 pinned apps. Unpin one first.").arg(ShellState.pinnedLimit), "app");
            return;
        }
        console.info(Log.apps, "pinned " + app);
        ShellState.setPinnedApps(Array.from(ShellState.pinnedApps).concat([app]));
    }

    /// Unpins the app with desktop entry ID `app`; with open windows it stays in the dock
    /// until they close.
    function unpin(app: string): void {
        // The state may name the app in another spelling that byId matched (refreshPinned).
        const kept = Array.from(ShellState.pinnedApps).filter(id => id !== app && DesktopEntries.byId(id)?.id !== app);
        if (kept.length === ShellState.pinnedApps.length)
            return;
        console.info(Log.apps, "unpinned " + app);
        ShellState.setPinnedApps(kept);
    }

    /// Starts the app with desktop entry ID `app`.
    function launch(app: string) {
        const e = root.entry(app);
        if (!e) {
            console.warn(Log.apps, "cannot launch '" + app + "': no such desktop entry");
            root.reportFailure(app, qsTr("It isn't installed, or its desktop entry is gone."));
            return;
        }
        console.info(Log.apps, "launching " + app + (root.viaUwsm ? " through uwsm" : ""));
        if (root.viaUwsm)
            root.runUwsm(app, [app + ".desktop"]);
        else
            e.execute();
    }

    /// Runs one of the app's own actions (such as "New Window") from its desktop entry.
    function launchAction(app: string, action: DesktopAction) {
        if (!action)
            return;
        console.info(Log.apps, "launching an action of " + app + (root.viaUwsm ? " through uwsm" : ""));
        if (root.viaUwsm)
            root.runUwsm(app, action.command);
        else
            action.execute();
    }

    /// Runs `command`, a program and its arguments that aren't a desktop entry (such as a
    /// terminal running the updater), the way apps start: through uwsm in the real session,
    /// detached in a development one. `app` is a fixed ASCII ID (uwsm's unit name, the log);
    /// `name` names it in a failure toast.
    function launchCommand(app: string, name: string, command: list<string>): void {
        console.info(Log.apps, "launching " + app + (root.viaUwsm ? " through uwsm" : ""));
        root.commandNames[app] = name;
        if (root.viaUwsm) {
            root.runUwsm(app, command);
            return;
        }
        // setsid -f detaches it from the shell, as Quickshell's own launching does, and
        // returns at once; the check first turns a missing program into exit 127.
        detachedLaunch.createObject(root, {
            "app": app,
            "command": ["sh", "-c", "command -v \"$1\" >/dev/null || exit 127; exec setsid -f \"$@\"", "sh"].concat(command),
            "running": true
        });
    }

    /// Opens a terminal: Ghostty, the one Kiri themes, as Super+Return does (labwc/rc.xml.in).
    function openTerminal(): void {
        root.launchCommand("ghostty", qsTr("The terminal"), ["ghostty"]);
    }

    /// Tells the user that `app` didn't start, with `reason`, in a toast.
    function reportFailure(app: string, reason: string): void {
        const name = root.entry(app)?.name || root.commandNames[app] || app;
        Notifications.post(qsTr("%1 didn't start").arg(name), reason, "app");
    }

    /// Runs `uwsm app -t service -a <app> -- <args>`; it exits once systemd has started the
    /// unit, so a failure is reported here.
    function runUwsm(app: string, args: list<string>) {
        uwsmLaunch.createObject(root, {
            "app": app,
            "command": ["uwsm", "app", "-t", "service", "-a", app, "--"].concat(args),
            "running": true
        });
    }

    Component.onCompleted: root.refreshPinned()

    Connections {
        function onPinnedAppsChanged() {
            root.refreshPinned();
        }

        target: ShellState
    }

    Connections {
        function onApplicationsChanged() {
            root.refreshPinned();
        }

        target: DesktopEntries
    }

    Component {
        id: detachedLaunch

        Process {
            id: detached

            property string app

            stderr: StdioCollector {
                id: detachedErrors
            }

            onExited: exitCode => {
                if (exitCode === 127) {
                    console.warn(Log.apps, "launching " + detached.app + " failed: " + detached.command[4] + " is not installed");
                    root.reportFailure(detached.app, qsTr("%1 isn't installed.").arg(detached.command[4]));
                } else if (exitCode !== 0) {
                    console.warn(Log.apps, "launching " + detached.app + " failed (exit " + exitCode + "): " + detachedErrors.text.trim());
                    root.reportFailure(detached.app, qsTr("It couldn't be started."));
                }
                detached.destroy();
            }
        }
    }

    Component {
        id: uwsmLaunch

        Process {
            id: proc

            property string app
            property bool didStart: false

            stderr: StdioCollector {
                id: errors
            }

            onStarted: proc.didStart = true
            // exitStatus is QProcess's: 0 for a normal exit, 1 for a crash.
            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0 || exitStatus !== 0) {
                    console.warn(Log.apps, "launching " + proc.app + " failed (uwsm exit " + exitCode + (exitStatus !== 0 ? ", crashed" : "") + "): " + errors.text.trim());
                    root.reportFailure(proc.app, qsTr("The session couldn't start it. The journal has the details."));
                }
                proc.destroy();
            }
            // When uwsm can't be started at all (not installed, not on PATH), Quickshell
            // 0.3.2 emits neither started nor exited, only running turning false.
            onRunningChanged: {
                if (!proc.running && !proc.didStart) {
                    console.warn(Log.apps, "launching " + proc.app + " failed: uwsm could not be started");
                    root.reportFailure(proc.app, qsTr("The session's app launcher (uwsm) isn't available."));
                    proc.destroy();
                }
            }
        }
    }
}
