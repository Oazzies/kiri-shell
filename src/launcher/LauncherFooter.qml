import QtQuick
import qs.components
import qs.services
import qs.theme

// LauncherFooter: the launcher's bottom row from design/Launcher.dc.html: the user's picture
// and name, then Lock, Restart and Shut down. Restart and Shut down take two clicks: the first
// turns the button into a red "Restart?" or "Shut down?", which a second click within a few
// seconds confirms (the launcher service keeps the state). Lock waits for the lock screen
// (Phase 6), and Restart and Shut down work only in the installed session: until then they're
// greyed out, and their tooltips say why.
Item {
    id: root

    implicitHeight: Tokens.launcherFooterButtonSize + 2 * Tokens.launcherFooterPaddingY

    // Runs `action` ("restart" or "shutdown"). A press from the keyboard keeps the keyboard
    // on the button that now shows: the one that was pressed is hidden, and a hidden item
    // loses focus.
    function press(action: string, pressed: Item, confirm: Item): void {
        const keyed = pressed.activeFocus;
        Launcher.power(action);
        if (keyed)
            confirm.forceActiveFocus();
    }

    Row {
        x: Tokens.launcherFooterPaddingLeft
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.launcherAvatarGap

        Icon {
            width: Tokens.launcherAvatarSize
            height: Tokens.launcherAvatarSize
            name: "avatar"
            color: Tokens.ink
            surface: Tokens.popup
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Session.userName
            textFormat: Text.PlainText
            color: Tokens.text
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeBody
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Tokens.launcherFooterPaddingRight
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.launcherFooterButtonGap

        IconButton {
            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            plain: true
            iconSize: Tokens.launcherFooterIconSize
            icon: "lock"
            label: qsTr("Lock")
            available: Session.canLock
            note: qsTr("arrives with the lock screen")
        }

        IconButton {
            id: restart

            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            visible: Launcher.armed !== "restart"
            plain: true
            iconSize: Tokens.launcherFooterIconSize
            icon: "restart"
            label: qsTr("Restart")
            available: Session.canRestart
            note: qsTr("only in the installed session")
            onClicked: root.press("restart", restart, confirmRestart)
        }

        Button {
            id: confirmRestart

            height: Tokens.launcherFooterButtonSize
            visible: Launcher.armed === "restart"
            kind: Button.Danger
            text: qsTr("Restart?")
            onClicked: Launcher.power("restart")
            onVisibleChanged: root.handBack(confirmRestart, restart)
        }

        IconButton {
            id: shutDown

            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            visible: Launcher.armed !== "shutdown"
            plain: true
            iconSize: Tokens.launcherFooterIconSize
            icon: "power"
            label: qsTr("Shut down")
            available: Session.canPowerOff
            note: qsTr("only in the installed session")
            onClicked: root.press("shutdown", shutDown, confirmShutDown)
        }

        Button {
            id: confirmShutDown

            height: Tokens.launcherFooterButtonSize
            visible: Launcher.armed === "shutdown"
            kind: Button.Danger
            text: qsTr("Shut down?")
            onClicked: Launcher.power("shutdown")
            onVisibleChanged: root.handBack(confirmShutDown, shutDown)
        }
    }

    // When a confirm button that had the keyboard hides again (timed out, or Escape), the
    // keyboard goes back to the button it came from. Qt takes active focus from an item as it
    // hides but leaves its `focus` set, so `focus` still tells.
    function handBack(confirm: Item, button: Item): void {
        if (!confirm.visible && confirm.focus)
            button.forceActiveFocus();
    }
}
