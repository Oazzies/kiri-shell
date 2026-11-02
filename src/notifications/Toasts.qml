pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// Toasts: new notifications at the top right of the screen with the focused window, under the
// bar, as design/Launcher.dc.html places one. They slide in from the right (design/Motion
// "Notification") and leave when their time is up, unless the pointer rests on them. The
// window exists only while toasts show, never takes the keyboard, and sits on the layer
// labwc hides under fullscreen windows; while one shows, the notification service holds new
// toasts anyway (automatic Do Not Disturb).
Scope {
    id: root

    /// The screen toasts show on: the one with the focused window, else the first.
    readonly property ShellScreen screen: {
        const name = Windows.active?.screens[0]?.name;
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0] ?? null;
    }
    // Keeps the window up while the last toast plays its exit animation.
    property bool lingering: false

    Connections {
        function onToastsChanged() {
            if (Notifications.toasts.length === 0) {
                root.lingering = true;
                linger.restart();
            }
        }

        target: Notifications
    }

    Timer {
        id: linger

        interval: Tokens.durationNotification * Tokens.exitFactor
        onTriggered: root.lingering = false
    }

    LazyLoader {
        active: root.screen !== null && (Notifications.toasts.length > 0 || root.lingering)

        // qmllint disable uncreatable-type
        // Quickshell's tooling types export PanelWindow only as an uncreatable interface;
        // the creatable implementation (WlrLayershell on Wayland) is chosen when the shell
        // runs.
        PanelWindow {
            // qmllint enable uncreatable-type
            screen: root.screen
            color: "transparent"
            implicitWidth: Tokens.toastWidth
            implicitHeight: Math.max(1, list.contentHeight)
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "greige-toasts"

            anchors {
                top: true
                right: true
            }

            // qmllint disable missing-property
            // `margins` is Quickshell's value type (Quickshell/margins), confirmed in the
            // installed quickshell-core.qmltypes; the linter can't see its members through
            // PanelWindow.
            margins.top: Tokens.barHeight + Tokens.popupOffset
            margins.right: Tokens.popupEdgeMargin
            // qmllint enable missing-property

            ListView {
                id: list

                anchors.fill: parent
                interactive: false
                spacing: Tokens.notificationListGap
                model: ScriptModel {
                    values: Notifications.toasts
                }

                add: Transition {
                    NumberAnimation {
                        property: "x"
                        from: Tokens.motionNotificationSlide
                        to: 0
                        duration: Tokens.durationNotification
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeEnter
                    }

                    NumberAnimation {
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Tokens.durationNotification
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeEnter
                    }
                }

                remove: Transition {
                    NumberAnimation {
                        property: "x"
                        to: Tokens.motionNotificationSlide
                        duration: Tokens.durationNotification * Tokens.exitFactor
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeExit
                    }

                    NumberAnimation {
                        property: "opacity"
                        to: 0
                        duration: Tokens.durationNotification * Tokens.exitFactor
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeExit
                    }
                }

                displaced: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: Tokens.durationQuick
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeMove
                    }
                }

                delegate: Item {
                    id: slot

                    required property var modelData

                    width: list.width
                    height: card.implicitHeight

                    NotificationCard {
                        id: card

                        width: parent.width
                        entry: slot.modelData
                        toast: true
                        onPlainClicked: Notifications.endToast(slot.modelData)
                        // A resident notification survives its action; its toast has done
                        // its job.
                        onActivated: Notifications.endToast(slot.modelData)
                    }

                    HoverHandler {
                        id: hover
                    }

                    // Starts again from the top when the pointer leaves, rather than ending a
                    // toast the moment it was read.
                    Timer {
                        interval: Notifications.toastDuration(slot.modelData)
                        running: interval > 0 && !hover.hovered
                        onTriggered: Notifications.endToast(slot.modelData)
                    }
                }
            }
        }
    }
}
