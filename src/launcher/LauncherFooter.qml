import QtQuick
import qs.components
import qs.services
import qs.theme

// LauncherFooter: the launcher's bottom row from design/Launcher.dc.html: the user's picture
// and name, then Lock, Restart and Shut down. Restart and Shut down take two clicks: the first
// turns the button into a red "Restart?" or "Shut down?", which a second click within a few
// seconds confirms (the session service keeps the state). Restart and Shut down work only
// in the installed session: elsewhere they're greyed out, and their tooltips say why. Not in
// the design (Phase 11a): the picture and name are a button that opens the session menu,
// Lock, Log out, Restart and Shut down. The last three ask the same way, on the red buttons
// here: Log out gets its own, "Log out?", which shows only while it's waiting.
Item {
    id: root

    implicitHeight: Tokens.launcherFooterButtonSize + 2 * Tokens.launcherFooterPaddingY

    // Runs `action` ("restart" or "shutdown"). A press from the keyboard keeps the keyboard
    // on the button that now shows: the one that was pressed is hidden, and a hidden item
    // loses focus.
    function press(action: string, pressed: Item, confirm: Item): void {
        const keyed = pressed.activeFocus;
        Session.press(action);
        if (keyed)
            confirm.forceActiveFocus();
    }

    // Arms `action` ("logout", "restart" or "shutdown") from the session menu, and gives
    // the keyboard to the red button that now asks, so Enter confirms.
    function arm(action: string, confirm: Item): void {
        Session.press(action);
        if (Session.armed === action)
            confirm.forceActiveFocus();
    }

    Rectangle {
        id: profile

        x: Tokens.launcherFooterPaddingLeft - Tokens.launcherProfilePaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: user.implicitWidth + 2 * Tokens.launcherProfilePaddingX
        height: Tokens.launcherFooterButtonSize
        radius: Tokens.radiusTile
        color: profileMouse.containsMouse || menu.opened ? Tokens.hoverOnPopup : Tokens.popup
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("%1, session menu").arg(Session.userName)
        Keys.onReturnPressed: menu.open(profile, 0, profile.height)
        Keys.onEnterPressed: menu.open(profile, 0, profile.height)
        Keys.onSpacePressed: menu.open(profile, 0, profile.height)

        Row {
            id: user

            x: Tokens.launcherProfilePaddingX
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.launcherAvatarGap

            Icon {
                width: Tokens.launcherAvatarSize
                height: Tokens.launcherAvatarSize
                name: "avatar"
                color: Tokens.ink
                surface: profile.color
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

        MouseArea {
            id: profileMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: menu.open(profile, 0, profile.height)
        }

        FocusRing {
            target: profile
            shown: profile.activeFocus
        }
    }

    Menu {
        id: menu

        items: [
            {
                "text": qsTr("Settings"),
                "run": () => Settings.open("")
            },
            {
                "separator": true
            },
            {
                "text": qsTr("Lock"),
                "run": () => Lock.lock()
            },
            {
                "separator": true
            },
            {
                "text": qsTr("Log out"),
                "disabled": !Session.canLogOut,
                "run": () => root.arm("logout", confirmLogOut)
            },
            {
                "text": qsTr("Restart"),
                "disabled": !Session.canRestart,
                "run": () => root.arm("restart", confirmRestart)
            },
            {
                "text": qsTr("Shut down"),
                "disabled": !Session.canPowerOff,
                "run": () => root.arm("shutdown", confirmShutDown)
            }
        ]
        onTriggered: index => menu.items[index].run()
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Tokens.launcherFooterPaddingRight
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.launcherFooterButtonGap

        Button {
            id: confirmLogOut

            height: Tokens.launcherFooterButtonSize
            visible: Session.armed === "logout"
            kind: Button.Danger
            text: qsTr("Log out?")
            onClicked: Session.press("logout")
            onVisibleChanged: {
                // Nothing to go back to: the keyboard returns to the profile button.
                if (!confirmLogOut.visible && confirmLogOut.focus)
                    profile.forceActiveFocus();
            }
        }

        IconButton {
            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            plain: true
            iconSize: Tokens.launcherFooterIconSize
            icon: "lock"
            label: qsTr("Lock")
            onClicked: Lock.lock()
        }

        IconButton {
            id: restart

            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            visible: Session.armed !== "restart"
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
            visible: Session.armed === "restart"
            kind: Button.Danger
            text: qsTr("Restart?")
            onClicked: Session.press("restart")
            onVisibleChanged: root.handBack(confirmRestart, restart)
        }

        IconButton {
            id: shutDown

            width: Tokens.launcherFooterButtonSize
            height: Tokens.launcherFooterButtonSize
            visible: Session.armed !== "shutdown"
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
            visible: Session.armed === "shutdown"
            kind: Button.Danger
            text: qsTr("Shut down?")
            onClicked: Session.press("shutdown")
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
