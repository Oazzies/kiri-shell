pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Wayland
import qs.desktop
import qs.services
import qs.theme

// LockSurface: the lock screen on one screen, as design/Lock.dc.html draws it: the desktop's
// sun, clock and date over the wallpaper colour, the user's name and the password row below
// them, and the chips in the bottom corners. Positions follow the desktop's scaling, so the
// sun and clock sit exactly where they were before locking. Sleep, Restart and Shut down run
// only in the installed session; Restart and Shut down ask twice, like the launcher's.
// All of that shows on the main screen only (services/Screens.qml). Another screen's surface
// is the plain wallpaper, and passes the keys it gets to the main one's field (KeyRelay).
WlSessionLockSurface {
    id: root

    /// Carries keys between the surfaces (LockScreen.qml).
    required property KeyRelay relay
    /// Whether this surface is on the main screen and shows the clock, password and chips.
    readonly property bool main: Screens.isMain(root.screen)
    /// Internal: whether the clock and sun are made, which is `main` one event-loop turn
    /// later (settleScene).
    property bool sceneWanted: false

    // Gives the keyboard, while this surface has it, to the field on the main screen, or to
    // the relay elsewhere.
    function takeKeys(): void {
        if (root.main)
            password.focusField();
        else
            content.forceActiveFocus();
    }

    // A surface can start on the main screen and move to its own a moment later (seen in
    // Quickshell 0.3.2 with two screens); deciding a turn later never builds a scene that's
    // torn down at once, whose clock would still run its queued placement.
    function settleScene(): void {
        root.sceneWanted = root.main;
    }

    Component.onCompleted: Qt.callLater(root.settleScene)
    // A surface that stops being main (its screen is no longer the leftmost) hides its field,
    // so whatever was typed there goes.
    onMainChanged: {
        Qt.callLater(root.settleScene);
        if (!root.main)
            password.clearField();
        root.takeKeys();
    }

    color: Tokens.wallpaper

    Item {
        id: content

        anchors.fill: parent
        Keys.onEscapePressed: Session.disarm()
        Keys.onPressed: event => {
            if (root.main)
                return;
            if (event.key === Qt.Key_Escape)
                Session.disarm();
            root.relay.keyPressed(event.key, event.text, event.modifiers);
            event.accepted = true;
        }
        Component.onCompleted: root.takeKeys()

        // Made only on the main screen, so the other screens' clocks don't tick unseen.
        Loader {
            id: scene

            /// The scene's layout (DesktopLayout.js), or null off the main screen.
            readonly property var layout: (scene.item as DesktopScene)?.layout ?? null

            anchors.fill: parent
            active: root.sceneWanted
            sourceComponent: DesktopScene {}
        }

        Column {
            id: form

            readonly property real formTop: scene.layout ? scene.layout.clockTop + (Tokens.lockFormTop - Tokens.desktopClockTop) * scene.layout.scale : 0

            visible: root.main && scene.layout !== null
            x: (scene.layout?.centreX ?? 0) - form.width / 2
            y: form.formTop
            width: Tokens.lockFormWidth
            spacing: Tokens.lockFormGap

            Text {
                width: form.width
                horizontalAlignment: Text.AlignHCenter
                text: Session.userName
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Tokens.clockBlack
                font.family: Tokens.fontDisplay
                font.pixelSize: Tokens.fontSizeLockUser
                font.weight: Tokens.fontWeightDisplay
                font.letterSpacing: Tokens.fontSizeLockUser * Tokens.trackingDisplay
            }

            PasswordRow {
                id: password

                width: form.width
            }
        }

        Text {
            x: form.x
            y: form.y + form.height + Tokens.lockProblemGap
            width: form.width
            visible: root.main && Lock.problem !== ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: Lock.problem
            textFormat: Text.PlainText
            // Not the warning red: at most screen sizes this line lies on the red sun.
            color: Tokens.clockBlack
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeBody
            font.weight: Tokens.fontWeightEmphasis
            Accessible.role: Accessible.AlertMessage
            Accessible.name: Lock.problem
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Tokens.lockChipMargin
            visible: root.main
            spacing: Tokens.lockChipGap

            LockChip {
                visible: Power.hasBattery
                interactive: false
                icon: "battery"
                iconWidth: Tokens.lockBatteryIconWidth
                text: qsTr("%1%").arg(Power.batteryPercent)
                label: qsTr("Battery %1%").arg(Power.batteryPercent)
            }

            LockChip {
                icon: "night"
                label: qsTr("Sleep")
                available: Session.canSuspend
                onClicked: Lock.sleep()
            }

            LockChip {
                icon: "restart"
                label: qsTr("Restart")
                available: Session.canRestart
                danger: Session.armed === "restart"
                text: danger ? qsTr("Restart?") : ""
                onClicked: Session.press("restart")
            }

            LockChip {
                icon: "power"
                label: qsTr("Shut down")
                available: Session.canPowerOff
                danger: Session.armed === "shutdown"
                text: danger ? qsTr("Shut down?") : ""
                onClicked: Session.press("shutdown")
            }
        }
    }

    // On the main screen: keys typed on the other screens type into this field.
    Connections {
        function onKeyPressed(key: int, text: string, modifiers: int) {
            password.typeKey(key, text, modifiers);
        }

        target: root.relay
        enabled: root.main
    }
}
