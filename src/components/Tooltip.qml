pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.theme

// Tooltip: the dark label from design/Controls.dc.html. It appears next to its target after
// the design's 500 ms delay and fades in. It never takes keyboard focus or input grabs, and
// its window exists only while it's shown (lazy), so idle surfaces carry no tooltip windows.
// Place it inside the item it describes and bind `shown` to that item's hover state.
Item {
    id: root

    /// The item the tooltip describes and is placed next to.
    required property Item target
    /// The label. An empty label shows nothing.
    property string text
    /// Whether the tooltip should show (usually the target's hover state); it waits for the
    /// delay first.
    property bool shown: false
    /// The side of the target the tooltip appears on: Edges.Bottom (bar) or Edges.Right (dock).
    property int edge: Edges.Bottom

    readonly property bool vertical: root.edge === Edges.Bottom || root.edge === Edges.Top

    onShownChanged: {
        if (!root.shown)
            loader.active = false;
    }

    // A one-shot delay, not polling: it runs only while the pointer rests on the target.
    Timer {
        interval: Tokens.tooltipDelay
        running: root.shown && root.text !== ""
        onTriggered: loader.active = true
    }

    LazyLoader {
        id: loader

        PopupWindow {
            // qmllint disable missing-property unqualified unresolved-type
            // The linter can't see PopupAnchor's properties through PopupWindow (Quickshell's core
            // and _Window modules import each other); they're confirmed in the installed
            // qmltypes and the v0.3.2 PopupAnchor docs.
            anchor.item: root.target
            anchor.edges: root.edge
            anchor.gravity: root.edge
            anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
            // qmllint enable missing-property unqualified unresolved-type
            grabFocus: false
            color: "transparent"
            visible: true
            // The gap to the target is transparent space inside the popup, on the target's side.
            implicitWidth: bubble.width + (root.vertical ? 0 : Tokens.tooltipOffset)
            implicitHeight: bubble.height + (root.vertical ? Tokens.tooltipOffset : 0)

            Rectangle {
                id: bubble

                x: root.edge === Edges.Right ? Tokens.tooltipOffset : 0
                y: root.edge === Edges.Bottom ? Tokens.tooltipOffset : 0
                width: label.implicitWidth + 2 * Tokens.tooltipPaddingX
                height: label.implicitHeight + 2 * Tokens.tooltipPaddingY
                radius: Tokens.radiusControl
                color: Tokens.ink

                NumberAnimation on opacity {
                    from: 0
                    to: 1
                    duration: Tokens.durationQuick
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Tokens.easeEnter
                }

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: root.text
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeCaption
                    color: Tokens.popup
                }
            }
        }
    }
}
