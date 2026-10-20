import QtQuick
import qs.theme

// IconButton: the square outlined button from design/Controls.dc.html, holding one icon of
// Greige's set. Used where a toolbar or popup needs an action without a label; its name for
// screen readers and its tooltip come from `label`.
Rectangle {
    id: root

    /// Name of the icon in theme/IconData.js.
    property string icon
    /// What the button does, for screen readers.
    property string label
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse

    /// Emitted when the button is clicked, or activated with Enter or Space.
    signal clicked

    implicitWidth: Tokens.controlHeight
    implicitHeight: Tokens.controlHeight
    radius: Tokens.radiusControl
    border.width: Tokens.borderWidth
    border.color: Tokens.border
    color: root.hovered && root.enabled ? Tokens.hover : Tokens.popup
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Icon {
        anchors.centerIn: parent
        width: Tokens.controlIconSize
        height: Tokens.controlIconSize
        name: root.icon
        color: root.enabled ? Tokens.ink : Tokens.controlDisabledText
        surface: root.color
    }

    FocusRing {
        target: root
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
