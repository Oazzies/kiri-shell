import QtQuick
import qs.components
import qs.theme

// SettingRow: one setting on a Settings page: its name and a line on what it does on the
// left, its control on the right, and a line under it as quick settings parts its rows.
// The control is the row's child; "Reset" shows when `resettable` and puts the default back.
Item {
    id: root

    /// The setting's name.
    property string title
    /// A line on what it does, or "".
    property string description
    /// Whether the setting differs from its default, so "Reset" shows.
    property bool resettable: false
    /// The control, placed on the right (a row's children go here).
    default property alias control: slot.data

    /// Emitted when "Reset" is clicked.
    signal reset

    width: parent ? parent.width : implicitWidth
    implicitHeight: Math.max(text.implicitHeight, slot.childrenRect.height) + 2 * Tokens.settingsRowPaddingY + Tokens.borderWidth

    Column {
        id: text

        y: Tokens.settingsRowPaddingY + (root.implicitHeight - Tokens.borderWidth - 2 * Tokens.settingsRowPaddingY - text.implicitHeight) / 2
        width: root.width - controls.width - Tokens.settingsRowGap

        Text {
            width: parent.width
            text: root.title
            wrapMode: Text.Wrap
            color: Tokens.text
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeBody
            font.weight: Tokens.fontWeightButton
        }

        Text {
            width: parent.width
            visible: root.description !== ""
            text: root.description
            wrapMode: Text.Wrap
            color: Tokens.inkSoft
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeCaption
        }
    }

    Row {
        id: controls

        anchors.right: parent.right
        y: Tokens.settingsRowPaddingY + (root.implicitHeight - Tokens.borderWidth - 2 * Tokens.settingsRowPaddingY - controls.height) / 2
        spacing: Tokens.buttonGap

        Button {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.resettable
            kind: Button.Plain
            text: qsTr("Reset")
            onClicked: root.reset()
        }

        Item {
            id: slot

            anchors.verticalCenter: parent.verticalCenter
            width: slot.childrenRect.width
            height: slot.childrenRect.height
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: root.width
        height: Tokens.borderWidth
        color: Tokens.wallpaper
    }
}
