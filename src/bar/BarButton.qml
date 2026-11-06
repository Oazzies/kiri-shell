import QtQuick
import qs.components
import qs.theme

// BarButton: the small button every top-bar item is drawn as (`.tb` in design/Main.dc.html):
// 22 px high, at least 24 wide, a soft hover tint. Its content (icons, text) goes inside and
// is laid out in a row. A button whose feature isn't built yet is `available: false`: drawn
// in the disabled colour, without hover, with a tooltip that says so. It never takes
// keyboard focus; the bar is pointer-only.
Rectangle {
    id: root

    /// The items shown in the button, laid out left to right.
    default property alias content: row.data
    /// Gap between the content items.
    property alias spacing: row.spacing
    /// Padding left of the content.
    property int paddingLeft: Tokens.barButtonPaddingX
    /// Padding right of the content.
    property int paddingRight: Tokens.barButtonPaddingX
    /// What the button is, for the tooltip and screen readers.
    property string label
    /// False draws the button greyed out and ignores clicks (features of later phases).
    property bool available: true
    /// Whether the button reacts to the pointer (hover tint, clicks).
    property bool interactive: true
    /// The colour content should use for its ink.
    readonly property color foreground: root.available ? Tokens.ink : Tokens.controlDisabledText
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse

    /// The colour the button shows over the bar, mid-fade included: an icon's cut-out uses it.
    readonly property color surface: Qt.tint(Tokens.panel, root.color)
    /// Internal: wheel movement not yet a whole step. Touchpads scroll in small pieces.
    property real wheelRemainder: 0

    /// Emitted on a left click, if the button is available and interactive.
    signal clicked
    /// Emitted when the wheel turns over the button, if it's available and interactive:
    /// whole steps, positive away from the user (up).
    signal scrolled(int steps)

    implicitHeight: Tokens.barButtonHeight
    implicitWidth: Math.max(Tokens.barButtonMinWidth, row.implicitWidth + root.paddingLeft + root.paddingRight)
    radius: Tokens.radiusBarButton
    color: root.hovered && root.available && root.interactive ? Tokens.hover : Tokens.hoverClear
    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        x: root.paddingLeft + (root.width - root.paddingLeft - root.paddingRight - row.implicitWidth) / 2
        spacing: Tokens.barButtonInnerGap
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive || !root.available
        onClicked: {
            if (root.available && root.interactive)
                root.clicked();
        }
        onWheel: wheel => {
            if (!root.available || !root.interactive)
                return;
            root.wheelRemainder += wheel.angleDelta.y / Tokens.wheelNotch;
            const steps = Math.trunc(root.wheelRemainder);
            if (steps !== 0) {
                root.wheelRemainder -= steps;
                root.scrolled(steps);
            }
        }
    }

    Tooltip {
        target: root
        text: root.available ? root.label : root.label + " · " + qsTr("coming soon")
        shown: root.hovered
    }
}
