pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// PasswordRow: the lock screen's password field from design/Lock.dc.html: dots centred in
// Montserrat on a line that thickens while the field has the keyboard, "PASSWORD" while it's
// empty, and an arrow that unlocks. Enter unlocks too; Escape empties the field. The
// password goes to the lock service and is cleared from the field at once.
Item {
    id: root

    /// Gives the field the keyboard.
    function focusField(): void {
        input.forceActiveFocus();
    }

    // Hands the typed password to the lock service and empties the field.
    function submit(): void {
        if (input.text === "" || Lock.checking)
            return;
        const password = input.text;
        input.clear();
        Lock.unlock(password);
    }

    implicitHeight: Tokens.lockRowHeight + Tokens.lockRowLine

    Text {
        anchors.fill: input
        visible: input.text === ""
        text: qsTr("Password").toUpperCase()
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Tokens.clockBlack
        font.family: Tokens.fontDisplay
        font.pixelSize: Tokens.lockPlaceholderSize
        font.weight: Tokens.fontWeightHeading
        font.letterSpacing: Tokens.lockPlaceholderSize * Tokens.trackingDateLine
    }

    TextInput {
        id: input

        // Space on the left to match the arrow's on the right, so the dots are centred.
        x: Tokens.lockRowHeight
        width: root.width - 2 * Tokens.lockRowHeight
        height: Tokens.lockRowHeight
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        echoMode: TextInput.Password
        focus: true
        clip: true
        enabled: !Lock.checking
        color: Tokens.clockBlack
        selectionColor: Tokens.ink
        selectedTextColor: Tokens.popup
        font.family: Tokens.fontDisplay
        font.pixelSize: Tokens.fontSizePassword
        font.weight: Tokens.fontWeightDisplay
        font.letterSpacing: Tokens.fontSizePassword * Tokens.trackingPassword
        Accessible.role: Accessible.EditableText
        Accessible.name: qsTr("Password")
        Accessible.passwordEdit: true
        Keys.onReturnPressed: root.submit()
        Keys.onEnterPressed: root.submit()
        Keys.onEscapePressed: input.clear()

        // Hidden while the placeholder shows (the thicker line already says the field has
        // the keyboard), so the caret doesn't cut through "PASSWORD".
        cursorDelegate: Rectangle {
            visible: input.activeFocus && input.text !== ""
            width: Tokens.lockRowLine
            color: Tokens.clockBlack
        }
    }

    Item {
        id: arrow

        x: root.width - Tokens.lockRowHeight
        width: Tokens.lockRowHeight
        height: Tokens.lockRowHeight
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Unlock")

        Icon {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.lockArrowSize
            height: Tokens.lockArrowSize
            name: "arrow"
            color: Tokens.clockBlack
            surface: Tokens.wallpaper
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.submit()
        }
    }

    Rectangle {
        y: Tokens.lockRowHeight
        width: root.width
        height: input.activeFocus ? Tokens.lockRowLineFocused : Tokens.lockRowLine
        color: Tokens.clockBlack
    }
}
