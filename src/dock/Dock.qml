pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// Dock: the app bar down the left edge of one screen, as `nav` in design/Main.dc.html: the
// pinned apps, then every other app with an open window, centred top to bottom, then the
// night light switch. Every screen's dock shows the same apps. Like the bar, it sits above
// normal windows (layer-shell Top), which labwc hides under fullscreen windows, and it
// reserves its width so windows don't go under it. It never takes the keyboard itself: an
// app's right-click menu gets the keys through its popup grab while it's open.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this dock belongs to: the main screen, supplied by Variants in shell.qml.
    required property ShellScreen modelData
    /// The screen's name, kept for the removal log line: when a monitor goes away, modelData
    /// is already null by the time this window is destroyed.
    property string screenName

    screen: root.modelData
    implicitWidth: Tokens.dockWidth
    exclusiveZone: Tokens.dockWidth
    color: Tokens.panel
    aboveWindows: true
    WlrLayershell.namespace: "kiri-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    Component.onCompleted: {
        root.screenName = root.modelData.name;
        console.info(Log.dock, "dock created on " + root.screenName);
    }
    Component.onDestruction: console.info(Log.dock, "dock removed from " + root.screenName)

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
                }
            }
        }

        Item {
            id: night

            width: column.width
            height: Tokens.dockButtonSize

            // The night light's switch, marked like a focused app while it's on. After a
            // failure it shows off, says why, and a click tries again.
            DockButton {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: "night"
                label: NightLight.problem !== "" ? qsTr("Night light: %1").arg(NightLight.problem) : qsTr("Night light")
                indicator: NightLight.active ? DockButton.Focused : DockButton.Idle
                onClicked: NightLight.toggle()
            }
        }
    }
}
