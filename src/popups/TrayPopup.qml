pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.SystemTray
import qs.components
import qs.services
import qs.theme

// TrayPopup: the hidden icons, opened by the bar's arrow. Every app tray icon lives here, so
// the bar never grows. The design draws only the arrow; the popup is a small card of icons,
// up to five a row, each with the bar's hover tint and a tooltip naming the app. A left click
// (or Enter) asks the app to show itself and closes; a right click (or the Menu key, or
// Shift+F10) opens the app's menu at the icon; a middle click and the wheel go to the app.
// The arrows move through the icons. The menu's state lives in services/Tray.qml; this file
// only shows it.
PopupSurface {
    id: root

    /// Internal: the cell the menu opens at.
    property Item menuCell: null
    /// Internal: true once a key moved through the icons: only then is the current one ringed.
    property bool keyed: false
    /// Internal: the icon the keys are on.
    property int current: 0

    // Closes a shown menu before another opens, and says whether it did: the new one then
    // waits a turn, so it opens at its own icon with a fresh window.
    function closeShownMenu(): bool {
        if (!menu.opened)
            return false;
        menu.close();
        Tray.closeMenu();
        return true;
    }

    // Does what a left click on icon `index` does.
    function activate(index: int): void {
        root.dropUnshownMenu();
        if (root.closeShownMenu()) {
            Qt.callLater(() => root.activate(index));
            return;
        }
        const item = Tray.items[index];
        if (!item)
            return;
        root.menuCell = cells.itemAt(index);
        if (Tray.activate(item))
            Popups.close();
    }

    // Opens the menu of icon `index` at its cell.
    function openMenu(index: int): void {
        root.dropUnshownMenu();
        if (root.closeShownMenu()) {
            Qt.callLater(() => root.openMenu(index));
            return;
        }
        const item = Tray.items[index];
        if (!item)
            return;
        root.menuCell = cells.itemAt(index);
        Tray.openMenu(item);
    }

    // Lets go of a menu the service opened but whose entries never came (an empty or slow
    // app menu), so it can't pop up later unasked; the user has moved on.
    function dropUnshownMenu(): void {
        if (Tray.menuOpen && !menu.opened)
            Tray.closeMenu();
    }

    // Opens the menu window at the menu's cell, once the service has entries for it.
    function showMenu(): void {
        if (Tray.menuOpen && !menu.opened && root.menuCell && Tray.menuEntries.length > 0)
            menu.open(root.menuCell, 0, root.menuCell.height);
    }

    // Moves the keyboard by `step` icons, staying inside the grid.
    function move(step: int): void {
        root.keyed = true;
        root.current = Math.max(0, Math.min(Tray.items.length - 1, root.current + step));
    }

    name: "tray"
    onShownChanged: {
        root.keyed = false;
        root.current = 0;
        if (!root.shown)
            Tray.closeMenu();
    }

    Connections {
        // The service opens and closes the menu (a click, or the app quitting); the menu
        // follows it. It opens once the app's entries have arrived over D-Bus, so it never
        // shows empty and grows.
        function onMenuOpenChanged() {
            if (!Tray.menuOpen)
                menu.close();
            else
                root.showMenu();
        }

        function onMenuEntriesChanged() {
            root.showMenu();
        }

        // An app quit: the keys stay on an icon that's still there.
        function onItemsChanged() {
            root.current = Math.max(0, Math.min(root.current, Tray.items.length - 1));
        }

        // The last tray app quit: nothing is left to show, and the arrow is gone.
        function onAvailableChanged() {
            if (!Tray.available && root.shown)
                Popups.close();
        }

        target: Tray
    }

    Rectangle {
        id: card

        implicitWidth: grid.implicitWidth + 2 * Tokens.trayCardPadding
        implicitHeight: grid.implicitHeight + 2 * Tokens.trayCardPadding
        color: Tokens.popup
        border.width: Tokens.borderWidth
        border.color: Tokens.border
        radius: Tokens.radiusPopup
        // Holds the popup's keyboard focus, so the keys below reach it.
        focus: true
        // While a menu is open the keys are its own; any that land here (in the moment the
        // menu reopens at a new size) do nothing, and Escape closes the menu, not the popup.
        Keys.onPressed: event => {
            event.accepted = true;
            if (menu.opened) {
                if (event.key === Qt.Key_Escape)
                    Tray.closeMenu();
                return;
            }
            root.dropUnshownMenu();
            if (event.key === Qt.Key_Left)
                root.move(-1);
            else if (event.key === Qt.Key_Right)
                root.move(1);
            else if (event.key === Qt.Key_Up)
                root.move(-Tokens.trayColumns);
            else if (event.key === Qt.Key_Down)
                root.move(Tokens.trayColumns);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.activate(root.current);
            else if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
                root.keyed = true;
                root.openMenu(root.current);
            } else {
                // Escape and the rest go on to the popup.
                event.accepted = false;
            }
        }

        Grid {
            id: grid

            x: Tokens.trayCardPadding
            y: Tokens.trayCardPadding
            columns: Math.min(Tokens.trayColumns, Math.max(1, Tray.items.length))
            spacing: Tokens.trayCellGap

            Repeater {
                id: cells

                model: Tray.items

                delegate: Rectangle {
                    id: cell

                    required property SystemTrayItem modelData
                    required property int index

                    width: Tokens.trayCellSize
                    height: Tokens.trayCellSize
                    radius: Tokens.radiusBarButton
                    color: mouse.containsMouse ? Tokens.hoverOnPopup : Tokens.popup
                    Accessible.role: Accessible.Button
                    Accessible.name: Tray.tooltip(cell.modelData)

                    AppIcon {
                        id: image

                        anchors.centerIn: parent
                        width: Tokens.barIconSize
                        height: Tokens.barIconSize
                        source: cell.modelData.icon
                        // An icon the app draws itself (not a theme icon) gets the initials
                        // of the app's tray name.
                        appId: cell.modelData.id
                        name: cell.modelData.title !== "" ? cell.modelData.title : cell.modelData.id
                        // Loaded on the main thread: Quickshell 0.3.2's icon provider warns
                        // about objects made on another thread when loaded asynchronously
                        // (seen in Phase 4d). These are a few 16 px theme icons, read only
                        // while the popup opens.
                        asynchronous: false
                    }

                    // An icon the theme doesn't have: the generic app icon.
                    Icon {
                        anchors.centerIn: parent
                        visible: image.missing
                        width: Tokens.barIconSize
                        height: Tokens.barIconSize
                        name: "app"
                        surface: Tokens.popup
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: mouse => {
                            root.current = cell.index;
                            if (mouse.button === Qt.RightButton)
                                root.openMenu(cell.index);
                            else if (mouse.button === Qt.MiddleButton)
                                Tray.secondaryActivate(cell.modelData);
                            else
                                root.activate(cell.index);
                        }
                        onWheel: wheel => {
                            const horizontal = wheel.angleDelta.x !== 0 && wheel.angleDelta.y === 0;
                            Tray.scroll(cell.modelData, horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
                        }
                    }

                    FocusRing {
                        target: cell
                        shown: root.keyed && cell.index === root.current && card.activeFocus
                    }

                    Tooltip {
                        target: cell
                        text: Tray.tooltip(cell.modelData)
                        shown: mouse.containsMouse && !menu.opened
                    }
                }
            }
        }
    }

    Menu {
        id: menu

        items: Tray.menuEntries
        // Submenus change its height; it was opened by a key or click here, so it may reopen.
        reopenToResize: true
        onSubmenuRequested: index => {
            if (!Tray.enter(index))
                menu.submenuRefused();
        }
        onBackRequested: Tray.back()
        onTriggered: index => {
            Tray.trigger(index);
            Popups.close();
        }
        // Closed by Escape or a click outside: the service lets go, and the keys come back
        // to the icons.
        onOpenedChanged: {
            if (menu.opened)
                return;
            if (Tray.menuOpen)
                Tray.closeMenu();
            card.forceActiveFocus();
        }
    }
}
