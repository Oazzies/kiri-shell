import QtQuick
import qs.theme

// Toggle: the on/off switch from design/Controls.dc.html. On is a dark track with a light
// knob on the right; off is a light outlined track with an outlined knob on the left. The
// knob sits 3 px from the edge either way (padding, or border plus padding), so it slides
// the same distance. Space or Enter flips it while it has keyboard focus.
Rectangle {
    id: root

    /// Whether the switch is on.
    property bool checked: false
    /// What the switch controls, for screen readers.
    property string label

    readonly property int knobInset: Tokens.toggleOnPadding

    /// Emitted when the user flips the switch, with the new state; the owner updates checked.
    signal toggled(bool checked)

    implicitWidth: Tokens.toggleWidth
    implicitHeight: Tokens.toggleHeight
    radius: Tokens.toggleHeight / 2
    color: root.checked ? Tokens.ink : Tokens.trackOff
    border.width: root.checked ? 0 : Tokens.borderWidth
    border.color: Tokens.borderStrong
    opacity: root.enabled ? 1 : Tokens.disabledOpacity
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onToggleAction: root.toggled(!root.checked)
    Keys.onSpacePressed: root.toggled(!root.checked)
    Keys.onReturnPressed: root.toggled(!root.checked)
    Keys.onEnterPressed: root.toggled(!root.checked)

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationToggle
        }
    }

    Rectangle {
        width: Tokens.toggleKnobSize
        height: Tokens.toggleKnobSize
        radius: Tokens.toggleKnobSize / 2
        y: root.knobInset
        x: root.checked ? root.width - root.knobInset - width : root.knobInset
        color: Tokens.popup
        border.width: root.checked ? 0 : Tokens.borderWidth
        border.color: Tokens.borderStrong

        // The knob travels, so with reduced motion it jumps; the fill still fades.
        Behavior on x {
            NumberAnimation {
                duration: Tokens.durationMove
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Tokens.easeEnter
            }
        }
    }

    FocusRing {
        target: root
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
