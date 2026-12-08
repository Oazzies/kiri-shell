pragma Singleton

import QtQuick
import Quickshell

// Menus: keeps one context menu (components/Menu.qml) open at a time. A menu says it's
// opening, and every other menu closes; a bar popup or the launcher opening closes it too.
Singleton {
    id: root

    /// Asks every open menu except `keep` (null for all) to close.
    signal closeRequested(Item keep)

    /// Called by a menu as it opens: every other menu closes.
    function opening(menu: Item): void {
        root.closeRequested(menu);
    }

    /// Closes whichever menu is open.
    function closeAll(): void {
        root.closeRequested(null);
    }
}
