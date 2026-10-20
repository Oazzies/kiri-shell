pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// Dock: the app bar down the left edge of one screen, as `nav` in design/Main.dc.html: the
// pinned apps, then every other app with an open window, centred top to bottom, then the
// night-mode toggle. Every screen's dock shows the same apps. Like the bar, it sits above
// normal windows (layer-shell Top), which labwc hides under fullscreen windows, and it
// reserves its width so windows don't go under it. It takes the keyboard only while one of
// its menus is open, so the menu can be driven by keys.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this dock belongs to, supplied by Variants over Quickshell.screens.
    required property ShellScreen modelData

    /// Number of this dock's items with an open menu.
    property int openMenus: 0

    screen: root.modelData
    implicitWidth: Tokens.dockWidth
    exclusiveZone: Tokens.dockWidth
    color: Tokens.panel
    aboveWindows: true
    WlrLayershell.namespace: "greige-dock"
    WlrLayershell.keyboardFocus: root.openMenus > 0 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    Component.onCompleted: console.info(Log.dock, "dock created on " + root.modelData.name)
    Component.onDestruction: console.info(Log.dock, "dock removed from " + root.modelData.name)

    anchors {
        top: true
        left: true
        bottom: true
    }

    Rectangle {
        width: Tokens.borderWidth
        color: Tokens.border

        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
    }

    // The column's width leaves out the 1 px border, so the tiles centre on the panel.
    Column {
        id: column

        width: root.width - Tokens.borderWidth
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.dockGap

        ListView {
            id: list

            width: column.width
            height: Math.min(list.contentHeight, root.height - night.height - column.spacing)
            spacing: Tokens.dockGap
            interactive: list.contentHeight > list.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: Apps.dockKeys
            }

            delegate: Item {
                id: slot

                required property string modelData

                width: list.width
                height: Tokens.dockButtonSize

                DockItem {
                    anchors.horizontalCenter: parent.horizontalCenter
                    modelData: slot.modelData
                    dockWindow: root
                    listY: column.y + list.y - list.contentY + slot.y
                    onMenuOpenChanged: root.openMenus += menuOpen ? 1 : -1
                }
            }
        }

        Item {
            id: night

            width: column.width
            height: Tokens.dockButtonSize

            DockButton {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: "night"
                label: qsTr("Night mode")
                available: false
            }
        }
    }
}
