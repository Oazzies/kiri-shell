import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// PopupSurface: the window a bar popup lives in. Each popup file is one of these, loaded only
// while the popups service says it's open or closing. It covers its screen below the bar,
// transparent, with the popup's content under the bar button that opened it; a click anywhere
// outside the content closes the popup and doesn't reach the window below. A separate click
// catcher would be a second window on the same layer, which could stack above the popup.
// While open it holds the keyboard (layer-shell Exclusive), so Escape works whatever had
// focus; it lets go as soon as it starts closing. It drops 8 px and fades in, then rises and
// fades out, as design/Motion.dc.html ("Popup from top bar") draws it. A popup that isn't
// opened from a bar button (the launcher) can instead rest at a fixed place and scale in,
// as the design's launcher does (restLeft, restTop, scales).
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The popup's name in the popups service, such as "calendar".
    required property string name
    /// The popup's content. It sizes itself; the surface places it.
    default property alias content: holder.data
    /// Whether the popup is open, as opposed to closing.
    readonly property bool shown: Popups.current === root.name
    /// Where the content centres, kept from when the popup opened: while it closes, the
    /// service may already describe the next popup.
    property real placedX: Popups.anchorX
    /// The point along the content's width that hangs under the anchor: its middle, unless a
    /// popup keeps one part under its button while another grows beside it.
    property real anchorPoint: body.width / 2
    /// How far the content sits above its resting place, for the entry and exit motion.
    property real slide: -Tokens.motionPopupDrop
    /// Where the content's left edge rests, from the screen's left, or -1 to hang it under the
    /// anchor (bar popups).
    property real restLeft: -1
    /// Where the content's top rests, below the bar.
    property real restTop: Tokens.popupOffset
    /// Whether the content scales and fades in over the base duration (the launcher), rather
    /// than dropping in over the quick one (bar popups).
    property bool scales: false
    /// Internal: the duration of the entry motion; the exit takes Tokens.exitFactor of it.
    readonly property int motionDuration: root.scales ? Tokens.durationBase : Tokens.durationQuick

    screen: Popups.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // Lets labwc window rules and screenshots identify popups.
    WlrLayershell.namespace: "kiri-popup"
    onShownChanged: {
        if (root.shown) {
            // Break the binding to the service while open, then keep the value while closing.
            root.placedX = Popups.anchorX;
            exit.stop();
            enter.restart();
        } else {
            enter.stop();
            exit.restart();
        }
    }
    Component.onCompleted: {
        root.placedX = Popups.anchorX;
        if (root.shown)
            enter.start();
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // qmllint disable missing-property
    // `margins` is Quickshell's value type (Quickshell/margins, with top, left, right and
    // bottom), confirmed in the installed quickshell-core.qmltypes; the linter can't see its
    // members through PanelWindow.
    margins.top: Tokens.barHeight
    // qmllint enable missing-property

    // The same popup opened from another bar button, or another screen's clock, moves there.
    Connections {
        function onAnchorXChanged() {
            if (root.shown)
                root.placedX = Popups.anchorX;
        }

        target: Popups
    }

    // Outside the content: close, and keep the click from the window below.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Popups.close()
    }

    // A focus scope, so a popup can give one of its items focus (for its own keys) and keys
    // it doesn't take still come here.
    FocusScope {
        id: body

        x: root.restLeft >= 0 ? root.restLeft : Math.max(Tokens.popupEdgeMargin, Math.min(root.placedX - root.anchorPoint, root.width - body.width - Tokens.popupEdgeMargin))
        y: root.restTop + (root.scales ? 0 : root.slide)
        scale: root.scales ? Tokens.motionScaleFrom : 1
        // From the content alone: the blocking area below is sized from the body, so a size
        // that counted it could grow but never shrink back.
        width: holder.childrenRect.width
        height: holder.childrenRect.height
        opacity: 0
        focus: true
        Keys.onEscapePressed: Popups.close()

        // Inside the content, a click that no control takes does nothing, rather than reach
        // the closing area behind it. Declared first, so the content stacks above it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: holder
        }
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: body
            property: "opacity"
            to: 1
            duration: root.motionDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeEnter
        }

        NumberAnimation {
            target: root
            property: "slide"
            to: 0
            duration: root.motionDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeEnter
        }

        NumberAnimation {
            target: body
            property: "scale"
            to: 1
            duration: root.motionDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeEnter
        }
    }

    SequentialAnimation {
        id: exit

        ParallelAnimation {
            NumberAnimation {
                target: body
                property: "opacity"
                to: 0
                duration: root.motionDuration * Tokens.exitFactor
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Tokens.easeExit
            }

            NumberAnimation {
                target: root
                property: "slide"
                to: -Tokens.motionPopupLift
                duration: root.motionDuration * Tokens.exitFactor
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Tokens.easeExit
            }

            NumberAnimation {
                target: body
                property: "scale"
                to: root.scales ? Tokens.motionScaleFrom : 1
                duration: root.motionDuration * Tokens.exitFactor
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Tokens.easeExit
            }
        }

        ScriptAction {
            script: Popups.finishedLeaving(root.name)
        }
    }
}
