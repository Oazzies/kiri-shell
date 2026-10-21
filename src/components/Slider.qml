import QtQuick
import qs.theme

// Slider: the volume/brightness slider from design/Popups.dc.html: a thin light track, an
// ink fill up to the knob, and a round ink knob with a ring in the popup colour. It reports
// moves and leaves the value to its owner, so a service (volume, brightness) stays the only
// source of truth. While dragging, the knob follows the pointer even if the owner is slow to
// answer. Left and Right step it while it has keyboard focus.
Item {
    id: root

    /// The current value, from 0 to 1.
    property real value: 0
    /// What the slider controls, for screen readers.
    property string label
    /// True while the knob is being dragged.
    readonly property bool pressed: mouse.pressed

    property real dragValue: 0
    readonly property real shownValue: root.pressed ? root.dragValue : Math.max(0, Math.min(1, root.value))
    readonly property real travel: root.width - Tokens.sliderKnobSize

    /// Emitted with the new value (0 to 1) whenever the user moves the slider.
    signal moved(real value)

    /// Moves the slider to the value under a pointer x position and reports it.
    function moveTo(x: real) {
        root.dragValue = root.travel > 0 ? Math.max(0, Math.min(1, (x - Tokens.sliderKnobSize / 2) / root.travel)) : 0;
        root.moved(root.dragValue);
    }

    /// Moves the slider by `delta` (a fraction of the range) and reports it.
    function step(delta: real) {
        root.moved(Math.max(0, Math.min(1, root.value + delta)));
    }

    implicitHeight: Tokens.sliderHeight
    activeFocusOnTab: root.enabled
    opacity: root.enabled ? 1 : Tokens.disabledOpacity
    Accessible.role: Accessible.Slider
    Accessible.name: root.label
    Keys.onLeftPressed: root.step(-Tokens.sliderKeyStep)
    Keys.onRightPressed: root.step(Tokens.sliderKeyStep)

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: root.width
        height: Tokens.sliderTrackHeight
        radius: Tokens.sliderTrackHeight / 2
        color: Tokens.trackOff

        Rectangle {
            width: knob.x + knob.width / 2
            height: parent.height
            radius: parent.radius
            color: Tokens.ink
        }
    }

    Rectangle {
        id: knob

        anchors.verticalCenter: parent.verticalCenter
        x: root.shownValue * root.travel
        width: Tokens.sliderKnobSize
        height: Tokens.sliderKnobSize
        radius: Tokens.sliderKnobSize / 2
        color: Tokens.ink
        border.width: Tokens.sliderKnobRing
        border.color: Tokens.popup
    }

    FocusRing {
        target: knob
        shown: root.activeFocus
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => root.moveTo(event.x)
        onPositionChanged: event => root.moveTo(event.x)
    }
}
