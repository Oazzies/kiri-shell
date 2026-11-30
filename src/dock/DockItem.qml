import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

// DockItem: one app in the dock, pinned or running. It looks itself up in Apps.dockByKey by
// its key, so it always shows the app's current windows. A click works like Windows'
// taskbar (Apps.clickDockItem): start the app, bring its window up, minimise it, or step
// through its windows. A right click opens a menu with "open a new window", the app's own
// actions from its desktop file, pinning or unpinning it, and closing its windows. It also tells the compositor where
// it is for each of the app's windows (setRectangle), for minimise animations that support it.
DockButton {
    id: root

    /// The item's key in Apps.dockByKey (a desktop entry ID, or "window:<app id>").
    required property string modelData
    /// The dock window this item is in; setRectangle needs it.
    required property QtObject dockWindow
    /// Where the dock's list sits in its window; the item's place on screen follows it.
    property real listY: 0

    /// The item's live data: { key, app, pinned, windows } (see DockModel.build).
    readonly property var info: Apps.dockByKey[root.modelData] ?? null
    /// The app's desktop entry, or null for a window without one.
    readonly property DesktopEntry entry: Apps.entry(root.info?.app ?? "")
    /// The app's open windows, oldest first.
    readonly property list<Toplevel> windows: root.info?.windows ?? []
    /// Index of the focused window among them, or -1.
    readonly property int focusedIndex: root.windows.indexOf(Windows.active)
    /// The entries of the right-click menu, each with the function it runs.
    readonly property var menuEntries: root.buildMenu()

    /// Returns the right-click menu entries for the app's current state.
    function buildMenu(): var {
        const entries = [];
        const e = root.entry;
        if (e) {
            entries.push({
                "text": e.name,
                "run": () => Apps.launch(root.info.app)
            });
            for (const action of e.actions)
                entries.push({
                    "text": action.name,
                    "run": () => Apps.launchAction(root.info.app, action)
                });
            // Only an app with a desktop entry can be pinned: a pin has to be able to start it.
            const app = root.info.app;
            entries.push({
                "separator": true
            });
            entries.push(root.info.pinned ? {
                "text": qsTr("Unpin from dock"),
                "run": () => Apps.unpin(app)
            } : {
                "text": qsTr("Pin to dock"),
                "run": () => Apps.pin(app)
            });
        }
        if (root.windows.length > 0) {
            if (entries.length > 0)
                entries.push({
                    "separator": true
                });
            entries.push({
                "text": root.windows.length === 1 ? qsTr("Close window") : qsTr("Close all windows"),
                "destructive": true,
                "run": () => root.windows.forEach(t => Windows.close(t))
            });
        }
        return entries;
    }

    /// Tells the compositor where this item is for each of the app's windows.
    function updateRectangles() {
        if (!root.dockWindow || root.windows.length === 0)
            return;
        const p = root.tile.mapToItem(null, 0, 0);
        const rect = Qt.rect(Math.round(p.x), Math.round(p.y), root.tile.width, root.tile.height);
        for (const t of root.windows)
            t.setRectangle(root.dockWindow, rect);
    }

    themeIcon: root.entry?.icon ?? ""
    appId: root.entry?.id ?? ""
    // A window without a desktop entry gets the initials of its app ID, never of its title.
    appName: root.entry?.name ?? (root.info?.app ?? "")
    appCategories: root.entry?.categories ?? []
    label: root.entry?.name ?? root.windows[0]?.title ?? root.modelData
    indicator: root.focusedIndex >= 0 ? DockButton.Focused : root.windows.length > 0 ? DockButton.Running : DockButton.Idle
    onClicked: Apps.clickDockItem(root.modelData)
    onMenuRequested: (x, y) => {
        if (root.menuEntries.length > 0)
            menu.open(root.tile, x, y);
    }
    onWindowsChanged: root.updateRectangles()
    onYChanged: root.updateRectangles()
    onListYChanged: root.updateRectangles()

    Menu {
        id: menu

        items: root.menuEntries
        onTriggered: index => root.menuEntries[index].run()
    }
}
