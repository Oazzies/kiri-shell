pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// PasswordRow: the lock screen's password field from design/Lock.dc.html: dots centred in
// Montserrat on a line that thickens while the field has the keyboard, "PASSWORD" while it's
// empty, and an arrow that unlocks. Enter unlocks too; Escape empties the field, or stops a
// check that's still running. The password goes to the lock service and is cleared from the
// field at once, undo history too (Undo and Redo do nothing here, so an earlier attempt can't
// be brought back). When PAM asks a question after the password, the field answers it.
Item {
    id: root

    /// Gives the field the keyboard.
    function focusField(): void {
        input.forceActiveFocus();
    }

    /// Takes a key typed on a screen without the field (KeyRelay) as if it were typed here:
    /// Qt's key code, the text it types and the modifiers held. Shortcuts aren't passed on.
    function typeKey(key: int, text: string, modifiers: int): void {
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            root.submit();
        } else if (key === Qt.Key_Escape) {
            root.clearField();
        } else if (input.readOnly || (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            return;
        } else if (key === Qt.Key_Backspace) {
            if (input.cursorPosition > 0)
                input.remove(input.cursorPosition - 1, input.cursorPosition);
        } else if (text !== "" && text.charCodeAt(0) >= 32) {
            input.insert(input.cursorPosition, text);
        }
    }

    // Stops a check that's still running, and empties the field.
    function clearField(): void {
        if (Lock.checking)
            Lock.cancel();
        input.text = "";
    }

    // Hands the typed password to the lock service and empties the field.
    function submit(): void {
        if (input.text === "" || (Lock.checking && !Lock.asking))
            return;
        const password = input.text;
        // Setting the text, unlike clear(), leaves nothing to undo.
        input.text = "";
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
        // Read-only rather than disabled, so it keeps the keyboard and Escape still works.
        readOnly: Lock.checking && !Lock.asking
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
        Keys.onEscapePressed: root.clearField()
        Keys.onPressed: event => {
            if (event.matches(StandardKey.Undo) || event.matches(StandardKey.Redo))
                event.accepted = true;
        }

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
