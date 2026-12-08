pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../services/NotificationModel.js" as NotificationModel
import qs.components
import qs.services
import qs.theme

// NotificationHistory: the notifications column of design/Popups.dc.html: a "Notifications"
// heading with "Clear all", then the cards, newest app first. An app with several
// notifications shows its newest card and a "+N more" button that opens the rest. It scrolls
// when it grows taller than `maxHeight`. It hides itself while the history is empty. Unlike
// the design, it all sits on one filled panel in the bar's colour, a step darker than the
// cards (Phase 11a): the heading and the gaps between cards showed the window behind.
Rectangle {
    id: root

    /// The most height the column may take; the list scrolls beyond it.
    property real maxHeight: Infinity

    /// Emitted after a card ran one of its notification's actions.
    signal activated

    // The history by app, each group's apps' names the list's model.
    readonly property var groups: NotificationModel.group(Notifications.history, e => Notifications.appNameOf(e))
    readonly property var groupNames: root.groups.map(g => g.appName)
    readonly property var groupsByApp: {
        const map = {};
        for (const g of root.groups)
            map[g.appName] = g;
        return map;
    }
    // Apps whose group is open, by name.
    property var expanded: ({})

    visible: Notifications.history.length > 0
    width: Tokens.notificationWidth + 2 * Tokens.notificationHistoryPadding
    height: column.implicitHeight + 2 * Tokens.notificationHistoryPadding
    color: Tokens.panel
    border.width: Tokens.borderWidth
    border.color: Tokens.border
    radius: Tokens.radiusPopup

    Column {
        id: column

        x: Tokens.notificationHistoryPadding
        y: Tokens.notificationHistoryPadding
        width: Tokens.notificationWidth
        spacing: Tokens.notificationListGap

        Item {
            width: column.width
            height: clear.implicitHeight

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.notificationHeaderPaddingX
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Notifications")
                color: Tokens.text
                font.family: Tokens.fontDisplay
                font.pixelSize: Tokens.fontSizeHeading
                font.weight: Tokens.fontWeightHeading
            }

            Button {
                id: clear

                anchors.right: parent.right
                anchors.rightMargin: Tokens.notificationHeaderPaddingX
                kind: Button.Plain
                text: qsTr("Clear all")
                paddingX: Tokens.notificationClearPaddingX
                implicitHeight: clear.labelHeight + 2 * Tokens.notificationClearPaddingY
                onClicked: Notifications.clearAll()
            }
        }

        ListView {
            id: list

            width: column.width
            height: Math.min(list.contentHeight, root.maxHeight - 2 * Tokens.notificationHistoryPadding - clear.implicitHeight - column.spacing)
            spacing: Tokens.notificationListGap
            clip: true
            interactive: list.contentHeight > list.height
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: root.groupNames
            }

            delegate: Column {
                id: group

                required property string modelData
                readonly property var entries: root.groupsByApp[group.modelData]?.entries ?? []
                readonly property bool open: root.expanded[group.modelData] === true

                width: list.width
                spacing: Tokens.notificationListGap

                Repeater {
                    model: group.open ? group.entries : group.entries.slice(0, 1)

                    delegate: NotificationCard {
                        required property var modelData

                        width: group.width
                        entry: modelData
                        onActivated: root.activated()
                    }
                }

                Button {
                    id: more

                    visible: group.entries.length > 1
                    kind: Button.Plain
                    text: group.open ? qsTr("Show less") : qsTr("+%1 more").arg(group.entries.length - 1)
                    paddingX: Tokens.notificationClearPaddingX
                    implicitHeight: more.labelHeight + 2 * Tokens.notificationClearPaddingY
                    onClicked: {
                        const next = Object.assign({}, root.expanded);
                        next[group.modelData] = !group.open;
                        root.expanded = next;
                    }
                }
            }
        }
    }
}
