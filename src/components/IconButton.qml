import QtQuick
import qs.theme

// IconButton: the square outlined button from design/Controls.dc.html, holding one icon of
// Greige's set. Used where a toolbar or popup needs an action without a label; its name for
// screen readers and its tooltip come from `label`. The plain look has no border and only
// shows its background on hover, as the calendar's month buttons in design/Popups.dc.html.
Rectangle {
    id: root

    /// Name of the icon in theme/IconData.js.
    property string icon
    /// What the button does, for screen readers.
    property string label
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse
    /// True for the plain look: no border, a background only on hover.
    property bool plain: false
    /// Size of the icon inside.
    property int iconSize: Tokens.controlIconSize

    /// Emitted when the button is clicked, or activated with Enter or Space.
    signal clicked

    implicitWidth: Tokens.controlHeight
    implicitHeight: Tokens.controlHeight
    radius: Tokens.radiusControl
    border.width: root.plain ? 0 : Tokens.borderWidth
    border.color: Tokens.border
    color: {
        if (root.plain)
            return root.hovered && root.enabled ? Tokens.hoverOnPopup : Tokens.hoverClear;
        return root.hovered && root.enabled ? Tokens.hover : Tokens.popup;
    }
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
        width: root.iconSize
        height: root.iconSize
        name: root.icon
        color: root.enabled ? Tokens.ink : Tokens.controlDisabledText
        // The colour behind the icon as it shows over a popup, mid-fade included.
        surface: Qt.tint(Tokens.popup, root.color)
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
