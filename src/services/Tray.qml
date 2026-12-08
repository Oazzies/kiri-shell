pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "TrayModel.js" as TrayModel

// Tray: the system tray behind the tray icons in quick settings (popups/TrayGrid.qml). Apps such as Steam or KDE
// Connect publish an icon and a menu over D-Bus (StatusNotifierItem); Quickshell's
// SystemTray keeps the list, acting as the session's tray watcher when nothing else does
// (Plasma's kded6 does in Plasma); shell.qml creates it at start-up (start()), so the
// watcher is there before any app looks for one. The open item menu lives here, so the grid
// only shows it: openMenu() reads the app's menu, enter() and back() move through submenus in place,
// trigger() runs an entry. Menu entries become components/Menu.qml entries in TrayModel.js.
// Only counts are logged, never what a menu says.
Singleton {
    id: root

    // qmllint disable missing-property
    // The linter can't see `values` on Quickshell's untyped object models (ObjectModel in the
    // v0.3.2 docs); it's there at run time.
    /// The tray items, in the order the apps registered them.
    readonly property list<SystemTrayItem> items: SystemTray.items.values
    // qmllint enable missing-property
    /// True while some app has a tray item: quick settings shows the icons.
    readonly property bool available: root.items.length > 0
    /// The item whose menu is open, or null.
    readonly property SystemTrayItem menuItem: root.openItem
    /// True while an item's menu is open.
    readonly property bool menuOpen: root.openItem !== null
    /// The open menu's entries, as components/Menu.qml takes them; in a submenu, a back
    /// entry comes first. A var: plain objects.
    readonly property var menuEntries: {
        // From the path alone, in one binding: built from `nested` and `appEntries`, it
        // briefly mixed a submenu's back entry with the menu above while both updated.
        const depth = root.path.length;
        const shown = depth > 0 ? (root.openers[depth - 1].children?.values ?? []) : [];
        return TrayModel.entries(shown.map(e => ({
                    "text": e.text,
                    "isSeparator": e.isSeparator,
                    "enabled": e.enabled,
                    "buttonType": e.buttonType,
                    "checkState": e.checkState,
                    "hasChildren": e.hasChildren
                })), depth > 1, qsTr("Back"));
    }

    // QML has no private properties; only this file writes these.
    /// Internal: the item behind `menuItem`. A destroyed item reads as null.
    property SystemTrayItem openItem: null
    /// Internal: the menus from the item's own down to the one shown. A var: Quickshell
    /// menu handles.
    property var path: []
    /// Internal: true while a submenu is shown.
    readonly property bool nested: root.path.length > 1
    /// Internal: one opener per menu level, top first. Each level stays open while a deeper
    /// one shows: Quickshell 0.3.2 drops a menu's loaded children once the menu above it is
    /// closed (seen in a probe), so one opener moved from level to level shows an empty
    /// submenu. Four levels: the top menu and three submenus deep.
    readonly property list<QsMenuOpener> openers: [
        QsMenuOpener {
            menu: root.path[0] ?? null
        },
        QsMenuOpener {
            menu: root.path[1] ?? null
        },
        QsMenuOpener {
            menu: root.path[2] ?? null
        },
        QsMenuOpener {
            menu: root.path[3] ?? null
        }
    ]
    /// Internal: the shown menu's entries (QsMenuEntry). A var: the opener's model values.
    readonly property var appEntries: root.path.length > 0 ? (root.openers[root.path.length - 1].children?.values ?? []) : []

    /// Returns the tooltip for `item`: its tooltip title, title or id.
    function tooltip(item: SystemTrayItem): string {
        return TrayModel.tooltip(item.tooltipTitle, item.title, item.id);
    }

    /// Does what a left click on `item` does: asks the app to show itself, or opens the
    /// menu of an app that has nothing else. Returns true if the app was asked.
    function activate(item: SystemTrayItem): bool {
        if (item.onlyMenu && item.hasMenu) {
            root.openMenu(item);
            return false;
        }
        item.activate();
        return true;
    }

    /// Does what a middle click on `item` does.
    function secondaryActivate(item: SystemTrayItem): void {
        item.secondaryActivate();
    }

    /// Sends a scroll of `delta` (angle units) to `item`.
    function scroll(item: SystemTrayItem, delta: int, horizontal: bool): void {
        item.scroll(delta, horizontal);
    }

    /// Opens the menu of `item`, if it has one.
    function openMenu(item: SystemTrayItem): void {
        if (!item.hasMenu)
            return;
        root.openItem = item;
        root.path = [item.menu];
    }

    /// Shows the submenu of menu entry `index` in place, up to three submenus deep. Returns
    /// false if it can't (not a submenu, or one level too deep).
    function enter(index: int): bool {
        const entry = root.appEntries[TrayModel.appIndex(index, root.nested)];
        if (!entry?.hasChildren || root.path.length >= root.openers.length) {
            console.info(Log.tray, "a submenu wasn't opened: too deep or gone");
            return false;
        }
        root.path = root.path.concat([entry]);
        return true;
    }

    /// Goes back from a submenu to the menu above it.
    function back(): void {
        if (!root.nested)
            return;
        root.path = root.path.slice(0, -1);
    }

    /// Runs menu entry `index` and closes the menu.
    function trigger(index: int): void {
        root.appEntries[TrayModel.appIndex(index, root.nested)]?.triggered();
        root.closeMenu();
    }

    /// Closes the open menu.
    function closeMenu(): void {
        root.openItem = null;
        root.path = [];
    }

    // An item that goes away (its app quit) takes its open menu with it.
    onOpenItemChanged: {
        if (root.openItem === null && root.path.length > 0)
            root.closeMenu();
    }

    onItemsChanged: console.info(Log.tray, "tray items: " + root.items.length)

    /// Called by shell.qml at start-up, which creates this service and the session's tray
    /// watcher with it: apps register their icons as they start, before quick settings
    /// first opens.
    function start(): void {
        console.info(Log.tray, "watching the tray, " + root.items.length + " item(s)");
    }
}
