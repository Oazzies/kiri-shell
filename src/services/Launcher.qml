pragma Singleton

import QtQuick
import Quickshell
import "LauncherModel.js" as LauncherModel
import qs.theme

// Launcher: the state behind the launcher (launcher/Launcher.qml, design/Launcher.dc.html):
// the apps it lists, what's typed, the category, which app is highlighted, and which power
// button waits for its second click. A Super tap toggles it (launcher/LauncherIpc.qml); it
// opens on the focused window's screen, as the "launcher" popup of the popups service, which
// also closes it on Escape, a click outside or a fullscreen window. The list is built from the
// desktop entries when the launcher opens, and again if they change while it's open; nothing
// runs while it's closed. Search and ranking are in LauncherModel.js.
Singleton {
    id: root

    /// Whether the launcher is open.
    readonly property bool open: Popups.current === "launcher"
    /// The launcher's categories, in the design's order.
    readonly property list<string> categories: LauncherModel.CATEGORIES
    /// What's typed in the search field.
    readonly property string query: root.typed
    /// The chosen category, one of `categories`.
    readonly property string category: root.chosen
    /// The apps shown, best first: plain objects { id, name, genericName, keywords,
    /// categories, icon, kiriIcon }. A var: a list of plain objects.
    readonly property var results: LauncherModel.results(root.entries, root.typed, root.chosen, ShellState.recentApps)
    /// Index of the highlighted app in `results`, or -1. With a query, the best match.
    readonly property int highlighted: root.results.length === 0 ? -1 : Math.min(root.picked, root.results.length - 1)
    /// The power button waiting for its confirming click: "restart", "shutdown" or "".
    readonly property string armed: root.armedAction

    /// Internal: the apps that can be listed, built by rebuild(). A var: plain objects.
    property var entries: []
    /// Internal: the state behind `query`.
    property string typed: ""
    /// Internal: the state behind `category`.
    property string chosen: "All"
    /// Internal: the highlighted index as chosen, before it's fitted to the results.
    property int picked: -1
    /// Internal: the state behind `armed`.
    property string armedAction: ""
    /// Internal: the app started last, remembered as recently used once the launcher has
    /// faded out, so the grid doesn't reorder while it fades.
    property string started: ""

    /// Opens the launcher on the focused window's screen, or closes it if it's open.
    function toggle(): void {
        // "toggle requested" is what scripts/smoke looks for: the Super key's route works.
        if (root.open) {
            console.info(Log.launcher, "toggle requested: closing");
            Popups.close();
            return;
        }
        const name = Windows.active?.screens[0]?.name ?? "";
        const screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0] ?? null;
        console.info(Log.launcher, "toggle requested: opening on " + (screen?.name ?? "no screen"));
        root.typed = "";
        root.chosen = "All";
        root.picked = -1;
        root.armedAction = "";
        root.rebuild();
        Popups.open("launcher", screen, 0);
    }

    /// Sets what's typed. Like the design, typing goes back to All, and the best match is
    /// highlighted.
    function search(text: string): void {
        root.typed = text;
        root.chosen = "All";
        root.picked = text.trim() === "" ? -1 : 0;
    }

    /// Chooses category `name`, one of `categories`.
    function choose(name: string): void {
        if (root.categories.indexOf(name) < 0)
            return;
        root.chosen = name;
        root.picked = -1;
    }

    /// Highlights the app at `index` in `results`, or none with -1.
    function highlight(index: int): void {
        root.picked = Math.max(-1, Math.min(index, root.results.length - 1));
    }

    /// Moves the highlight by `step` places in the results, stopping at either end.
    function move(step: int): void {
        if (root.results.length === 0)
            return;
        root.picked = Math.max(0, Math.min((root.highlighted < 0 ? -1 : root.highlighted) + step, root.results.length - 1));
    }

    /// Starts app `id` (a desktop entry ID), remembers it as recently used, and closes.
    function launch(id: string): void {
        if (id === "")
            return;
        Apps.launch(id);
        root.started = id;
        Popups.close();
    }

    /// Starts the highlighted app, if any.
    function launchHighlighted(): void {
        const e = root.results[root.highlighted];
        if (e)
            root.launch(e.id);
    }

    /// Restart or Shut down ("restart" or "shutdown"): the first press arms it for
    /// Tokens.sessionConfirmWindow, a second one within that time runs it, unless it comes
    /// within Tokens.sessionConfirmGuard (a double-click or a held key). Does nothing where
    /// the session can't run it.
    function power(action: string): void {
        if (action === "restart" ? !Session.canRestart : action === "shutdown" ? !Session.canPowerOff : true)
            return;
        if (root.armedAction !== action) {
            root.armedAction = action;
            disarmTimer.restart();
            guardTimer.restart();
            return;
        }
        if (guardTimer.running)
            return;
        root.disarm();
        if (action === "restart")
            Session.restart();
        else
            Session.powerOff();
    }

    /// Lets go of an armed power button.
    function disarm(): void {
        disarmTimer.stop();
        root.armedAction = "";
    }

    // Reads the desktop entries into plain objects for the model, without the hidden ones.
    function rebuild(): void {
        const list = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay)
                continue;
            list.push({
                "id": e.id,
                "name": e.name,
                "genericName": e.genericName,
                "keywords": Array.from(e.keywords),
                "categories": Array.from(e.categories),
                "icon": e.icon,
                "kiriIcon": Apps.pinned.find(p => p.app === e.id)?.icon ?? ""
            });
        }
        root.entries = list;
    }

    onOpenChanged: {
        if (!root.open)
            root.disarm();
    }

    Connections {
        // Apps installed or removed while the launcher is open show at once.
        function onApplicationsChanged() {
            if (root.open)
                root.rebuild();
        }

        target: DesktopEntries
    }

    Connections {
        // Once the launcher has faded out (or opened again), the app started from it counts
        // as recently used.
        function onLeavingChanged() {
            if (Popups.leaving === "launcher" || root.started === "")
                return;
            ShellState.setRecentApps(LauncherModel.remember(Array.from(ShellState.recentApps), root.started));
            root.started = "";
        }

        target: Popups
    }

    Timer {
        id: disarmTimer

        interval: Tokens.sessionConfirmWindow
        onTriggered: root.armedAction = ""
    }

    // Runs only just after arming; see power().
    Timer {
        id: guardTimer

        interval: Tokens.sessionConfirmGuard
    }
}
