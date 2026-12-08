pragma ComponentBehavior: Bound

import QtQuick
import "../services/ClipboardModel.js" as ClipboardModel
import qs.components
import qs.services
import qs.theme

// ClipboardPopup: the clipboard history the bar's clipboard icon and Super+V open. The design
// draws no such popup. It's one filled panel (Phase 11a; the heading used to sit on whatever
// window was behind), with the notification column's heading and "Clear all", a divider, and
// the entries, newest first, one row each with a line between: an icon for the kind (text,
// link, image, other data), the entry's text, and under it what it is ("Text", the link's
// host, "PNG · 640×480 · 12 KiB"). A click (or Enter) puts an entry back on the clipboard
// and closes; the row's remove button, a right click or Delete removes it. Up and Down move
// through the list. The history is read again each time it opens.
PopupSurface {
    id: root

    // Puts the entry at `index` back on the clipboard and closes.
    function pick(index: int): void {
        const entry = Clipboard.entries[index];
        if (!entry)
            return;
        Clipboard.copy(entry.id);
        Popups.close();
    }

    // Removes the entry at `index` from the history; the list keeps its place.
    function drop(index: int): void {
        const entry = Clipboard.entries[index];
        if (!entry)
            return;
        root.keepIndex = index;
        Clipboard.remove(entry.id);
    }

    /// Internal: the row to return to when the history is read again after a removal, or -1.
    property int keepIndex: -1

    name: "clipboard"
    onShownChanged: {
        if (!root.shown)
            return;
        list.keyboardUsed = false;
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        Clipboard.refresh();
    }
    Component.onCompleted: Clipboard.refresh()

    Connections {
        // A new model sends the list back to its top; after a removal, return to that row.
        function onEntriesChanged() {
            if (root.keepIndex < 0)
                return;
            list.currentIndex = Math.min(root.keepIndex, list.count - 1);
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
            root.keepIndex = -1;
        }

        target: Clipboard
    }

    Rectangle {
        id: panel

        width: Tokens.notificationWidth
        height: column.implicitHeight + 2 * Tokens.clipboardPanelPadding
        color: Tokens.popup
        border.width: Tokens.borderWidth
        border.color: Tokens.border
        radius: Tokens.radiusPopup

        Column {
            id: column

            x: Tokens.clipboardPanelPadding
            y: Tokens.clipboardPanelPadding
            width: panel.width - 2 * Tokens.clipboardPanelPadding
            spacing: Tokens.clipboardPanelGap

            Item {
                width: column.width
                height: clear.implicitHeight

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Tokens.clipboardRowPaddingX
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Clipboard")
                    color: Tokens.text
                    font.family: Tokens.fontDisplay
                    font.pixelSize: Tokens.fontSizeHeading
                    font.weight: Tokens.fontWeightHeading
                }

                Button {
                    id: clear

                    anchors.right: parent.right
                    visible: Clipboard.entries.length > 0
                    kind: Button.Plain
                    text: qsTr("Clear all")
                    paddingX: Tokens.notificationClearPaddingX
                    implicitHeight: clear.labelHeight + 2 * Tokens.notificationClearPaddingY
                    onClicked: Clipboard.clear()
                }
            }

            Rectangle {
                width: column.width
                height: Tokens.borderWidth
                color: Tokens.wallpaper
            }

            Text {
                id: empty

                x: Tokens.clipboardRowPaddingX
                visible: list.count === 0
                height: Tokens.clipboardRowHeight
                verticalAlignment: Text.AlignVCenter
                text: Clipboard.available ? qsTr("Nothing copied yet") : qsTr("Clipboard history unavailable")
                color: Tokens.inkSoft
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.fontSizeBody
            }

            ListView {
                id: list

                /// True once a key moved through the list: only then is the current row marked.
                property bool keyboardUsed: false

                width: column.width
                height: Math.min(list.contentHeight, Tokens.clipboardListMaxHeight)
                visible: list.count > 0
                clip: true
                interactive: list.contentHeight > list.height
                boundsBehavior: Flickable.StopAtBounds
                // Holds the popup's focus, so the keys below reach it; Escape goes on to the
                // surface.
                focus: true
                keyNavigationEnabled: true
                model: Clipboard.entries
                Keys.onUpPressed: event => {
                    list.keyboardUsed = true;
                    event.accepted = false;
                }
                Keys.onDownPressed: event => {
                    list.keyboardUsed = true;
                    event.accepted = false;
                }
                Keys.onReturnPressed: root.pick(list.currentIndex)
                Keys.onEnterPressed: root.pick(list.currentIndex)
                Keys.onDeletePressed: root.drop(list.currentIndex)

                delegate: Item {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property string kind: ClipboardModel.kind(row.modelData)
                    // Marked by the pointer, or by the keys once they've moved.
                    readonly property bool marked: hover.hovered || (row.ListView.isCurrentItem && list.activeFocus && list.keyboardUsed)

                    width: ListView.view.width
                    height: Tokens.clipboardRowHeight

                    HoverHandler {
                        id: hover
                    }

                    Rectangle {
                        id: fill

                        anchors.fill: parent
                        radius: Tokens.radiusTile
                        color: row.marked ? Tokens.hoverOnPopup : Tokens.popup
                    }

                    // The line between rows, under each but the last.
                    Rectangle {
                        x: Tokens.clipboardRowPaddingX
                        y: row.height - height
                        width: row.width - 2 * Tokens.clipboardRowPaddingX
                        height: Tokens.borderWidth
                        visible: row.index < list.count - 1 && !row.marked
                        color: Tokens.wallpaper
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                root.drop(row.index);
                            else
                                root.pick(row.index);
                        }
                    }

                    Icon {
                        id: kindIcon

                        x: Tokens.clipboardRowPaddingX
                        anchors.verticalCenter: parent.verticalCenter
                        width: Tokens.clipboardRowIconSize
                        height: Tokens.clipboardRowIconSize
                        name: row.kind === "image" ? "image" : row.kind === "data" ? "archive" : row.kind === "link" ? "link" : "textFile"
                        color: Tokens.inkSoft
                        surface: fill.color
                    }

                    Column {
                        anchors.left: kindIcon.right
                        anchors.leftMargin: Tokens.clipboardRowIconGap
                        anchors.right: remove.left
                        anchors.rightMargin: Tokens.clipboardRowIconGap
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Tokens.clipboardRowLineGap

                        Text {
                            width: parent.width
                            text: ClipboardModel.title(row.modelData, {
                                "image": qsTr("Image"),
                                "data": qsTr("Data")
                            })
                            // Plain text, never markup: the entry is whatever was copied.
                            textFormat: Text.PlainText
                            maximumLineCount: 1
                            elide: Text.ElideRight
                            color: Tokens.text
                            font.family: Tokens.fontUi
                            font.pixelSize: Tokens.fontSizeBody
                        }

                        Text {
                            width: parent.width
                            text: ClipboardModel.detail(row.modelData, {
                                "text": qsTr("Text"),
                                "link": qsTr("Link")
                            })
                            textFormat: Text.PlainText
                            maximumLineCount: 1
                            elide: Text.ElideRight
                            color: Tokens.inkSoft
                            font.family: Tokens.fontUi
                            font.pixelSize: Tokens.fontSizeCaption
                        }
                    }

                    IconButton {
                        id: remove

                        anchors.right: parent.right
                        anchors.rightMargin: Tokens.clipboardRowPaddingX
                        anchors.verticalCenter: parent.verticalCenter
                        plain: true
                        // Kept in the layout, so the text doesn't reflow as rows are marked.
                        opacity: row.marked ? 1 : 0
                        enabled: row.marked
                        icon: "trash"
                        label: qsTr("Remove from history")
                        onClicked: root.drop(row.index)
                    }
                }
            }
        }
    }
}
