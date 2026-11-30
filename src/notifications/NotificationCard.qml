pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// NotificationCard: one notification, as design/Popups.dc.html draws a history card (icon,
// title, time, body, a progress bar from the "value" hint, action buttons with the first one
// filled) and design/Launcher.dc.html a toast (a smaller icon centred beside the text, no
// time). Text is shown as plain text, never as markup. A left click runs the notification's
// default action; a right or middle click dismisses it.
Rectangle {
    id: root

    /// The notification: an entry of Notifications.history or Notifications.toasts.
    required property var entry
    /// True to draw it as a toast rather than a history card.
    property bool toast: false

    readonly property var icon: Notifications.iconFor(root.entry)
    readonly property real progress: Notifications.progressOf(root.entry)
    /// The buttons the card shows: [{ label, index }] (Notifications.buttonsOf).
    readonly property var buttons: Notifications.buttonsOf(root.entry)

    /// Emitted after a click or button ran one of the notification's actions.
    signal activated
    /// Emitted after a left click on a card that has no default action to run.
    signal plainClicked

    implicitHeight: row.implicitHeight + 2 * Tokens.notificationPadding
    color: Tokens.popup
    border.width: Tokens.borderWidth
    border.color: Tokens.border
    radius: Tokens.radiusPopup

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button !== Qt.LeftButton) {
                Notifications.dismiss(root.entry);
                return;
            }
            const action = Notifications.defaultAction(root.entry);
            if (!action) {
                root.plainClicked();
                return;
            }
            Notifications.invoke(root.entry, action);
            root.activated();
        }
    }

    Row {
        id: row

        x: Tokens.notificationPadding
        y: Tokens.notificationPadding
        width: root.width - 2 * Tokens.notificationPadding
        spacing: root.toast ? Tokens.toastIconGap : Tokens.notificationIconGap

        Item {
            id: iconBox

            readonly property int size: root.toast ? Tokens.toastIconSize : Tokens.notificationIconSize

            width: iconBox.size
            height: iconBox.size
            // A toast centres its icon beside the text; a history card aligns it to the top.
            y: root.toast ? Math.max(0, (lines.height - iconBox.size) / 2) : 0

            Icon {
                anchors.fill: parent
                visible: root.icon.icon !== undefined || (root.icon.app !== undefined && appIcon.missing)
                name: root.icon.icon ?? "app"
                surface: Tokens.popup
            }

            AppIcon {
                id: appIcon

                anchors.fill: parent
                visible: root.icon.app !== undefined
                source: root.icon.app ?? ""
                appId: root.icon.appId ?? ""
                name: root.icon.name ?? ""
                categories: root.icon.categories ?? []
            }

            Image {
                anchors.fill: parent
                visible: root.icon.image !== undefined
                source: root.icon.image ?? ""
                sourceSize: Qt.size(iconBox.size, iconBox.size)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        Column {
            id: lines

            width: row.width - iconBox.width - row.spacing
            spacing: root.toast ? Tokens.toastTextGap : Tokens.notificationTextGap

            Item {
                width: lines.width
                height: Math.max(title.implicitHeight, time.implicitHeight)

                Text {
                    id: title

                    width: parent.width - (time.visible ? time.implicitWidth + Tokens.buttonGap : 0)
                    text: Notifications.summaryOf(root.entry)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Tokens.text
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeTitle
                    font.weight: Tokens.fontWeightTitle
                }

                Text {
                    id: time

                    anchors.right: parent.right
                    anchors.baseline: title.baseline
                    visible: !root.toast
                    text: Notifications.ago(root.entry)
                    color: Tokens.inkSoft
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeCaption
                }
            }

            Text {
                id: body

                width: lines.width
                visible: body.text !== ""
                text: Notifications.bodyOf(root.entry)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: root.toast ? 1 : Tokens.notificationBodyLines
                elide: Text.ElideRight
                lineHeight: root.toast ? 1 : Tokens.notificationBodyLineHeight
                color: Tokens.inkSoft
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.fontSizeBody
            }

            Rectangle {
                width: lines.width
                height: Tokens.notificationProgressHeight
                visible: root.progress >= 0
                radius: height / 2
                color: Tokens.trackOff

                Rectangle {
                    width: parent.width * Math.max(0, root.progress)
                    height: parent.height
                    radius: parent.radius
                    color: Tokens.ink
                }
            }

            Row {
                visible: root.buttons.length > 0
                topPadding: Tokens.notificationActionsTop
                spacing: Tokens.buttonGap

                Repeater {
                    model: root.buttons

                    delegate: Button {
                        required property var modelData
                        required property int index

                        kind: index === 0 ? Button.Primary : Button.Secondary
                        text: modelData?.label ?? ""
                        implicitHeight: Tokens.notificationButtonHeight
                        paddingX: Tokens.notificationButtonPaddingX
                        onClicked: {
                            Notifications.press(root.entry, modelData.index);
                            root.activated();
                        }
                    }
                }
            }
        }
    }
}
