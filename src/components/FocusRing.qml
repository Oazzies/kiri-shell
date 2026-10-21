import QtQuick
import qs.theme

// FocusRing: the keyboard-focus outline from design/Main.dc.html (2 px in the text colour,
// 1 px outside the control), shown only while the control has keyboard focus. Every control
// that can take focus uses it, so focus looks the same everywhere.
Rectangle {
    id: root

    /// The item the ring surrounds; the ring follows its shape.
    required property Item target
    /// True while the ring shows: by default while the target has keyboard focus. A control
    /// that rings a part of itself (the slider's knob) binds its own focus here.
    property bool shown: root.target.activeFocus
    /// Corner radius of the target, if it isn't a Rectangle (which reports its own).
    property real targetRadius: (root.target as Rectangle)?.radius ?? 0

    readonly property int inset: Tokens.focusOffset + Tokens.focusWidth

    anchors.fill: root.target
    anchors.margins: -root.inset
    radius: root.targetRadius + root.inset
    color: "transparent"
    border.width: Tokens.focusWidth
    border.color: Tokens.text
    visible: root.shown
}
