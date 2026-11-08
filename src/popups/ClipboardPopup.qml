pragma ComponentBehavior: Bound

import QtQuick
import "../services/ClipboardModel.js" as ClipboardModel
import qs.components
import qs.services
import qs.theme

// ClipboardPopup: the clipboard history the bar's clipboard icon and Super+V open. The design
// draws no such popup, so it's built like the notification column of design/Popups.dc.html: a
// "Clipboard" heading with "Clear all", then one card of entries, newest first, two lines of
// text each, or "Image · PNG · 12 KiB". A click (or Enter) puts an entry back on the
// clipboard and closes; a right click (or Delete) removes it. Up and Down move through the
// list. The history is read again each time it opens.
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

    Column {
        id: column

        width: Tokens.notificationWidth
        spacing: Tokens.notificationListGap

        Item {
            width: column.width
            height: clear.implicitHeight

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.notificationHeaderPaddingX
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
                anchors.rightMargin: Tokens.notificationHeaderPaddingX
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
            height: (list.count > 0 ? list.height : empty.implicitHeight) + 2 * Tokens.clipboardCardPadding
            color: Tokens.popup
            border.width: Tokens.borderWidth
            border.color: Tokens.border
            radius: Tokens.radiusPopup

            Text {
                id: empty

                x: Tokens.clipboardCardPadding + Tokens.clipboardRowPaddingX
                y: Tokens.clipboardCardPadding + Tokens.clipboardRowPaddingY
                visible: list.count === 0
                // The padding below the text, as a row has.
                bottomPadding: 2 * Tokens.clipboardRowPaddingY
                text: Clipboard.available ? qsTr("Nothing copied yet") : qsTr("Clipboard history unavailable")
                color: Tokens.inkSoft
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.fontSizeBody
            }

            ListView {
                id: list

                /// True once a key moved through the list: only then is the current row ringed.
                property bool keyboardUsed: false

                x: Tokens.clipboardCardPadding
                y: Tokens.clipboardCardPadding
                width: parent.width - 2 * Tokens.clipboardCardPadding
                height: Math.min(list.contentHeight, Tokens.clipboardListMaxHeight)
                visible: list.count > 0
                spacing: Tokens.clipboardRowGap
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

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    height: label.implicitHeight + 2 * Tokens.clipboardRowPaddingY
                    radius: Tokens.radiusTile
                    color: mouse.containsMouse ? Tokens.hoverOnPopup : Tokens.popup

                    Text {
                        id: label

                        x: Tokens.clipboardRowPaddingX
                        y: Tokens.clipboardRowPaddingY
                        width: row.width - 2 * Tokens.clipboardRowPaddingX
                        text: ClipboardModel.label(row.modelData, qsTr("Image"), qsTr("Data"))
                        // Plain text, never markup: the entry is whatever was copied.
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: Tokens.clipboardRowLines
                        elide: Text.ElideRight
                        color: row.modelData.binary ? Tokens.inkSoft : Tokens.text
                        font.family: Tokens.fontUi
                        font.pixelSize: Tokens.fontSizeBody
                    }

                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                root.drop(row.index);
                            else
                                root.pick(row.index);
                        }
                    }

                    FocusRing {
                        target: row
                        shown: row.ListView.isCurrentItem && list.activeFocus && list.keyboardUsed
                    }
                }
            }
        }
    }
}
