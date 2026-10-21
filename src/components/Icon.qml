pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../theme/IconData.js" as IconData
import qs.services
import qs.theme

// Icon: draws one icon of Greige's custom set (theme/IconData.js) as vector paths with Qt
// Quick Shapes, scaled from the icon's grid to the item's size like an SVG viewBox, so it
// stays sharp at any scale. Shapes rather than an Image of the SVG: an Image of a data: URL
// makes Qt probe every installed image-format plugin to guess the format, which cost about
// 25 MiB and a decoder thread for the first icon (measured in Phase 2, docs/performance.md).
// An unknown name draws the generic "app" icon and logs one warning. Grey an icon out with
// `color`, not opacity: its parts are separate layers, so opacity on it or a parent shows
// the cut-out glyph's layer through to the ink below it.
Item {
    id: root

    /// Name of the icon in theme/IconData.js, such as "terminal" or "volume".
    property string name
    /// The ink: the container of an app icon, or the colour of a tray icon.
    property color color: Tokens.ink
    /// The surface the icon sits on, which shows through its cut-out glyph.
    property color surface: Tokens.panel

    readonly property string resolvedName: IconData.has(root.name) ? root.name : "app"
    readonly property var grid: IconData.grid(root.resolvedName)

    /// Returns the colour for a part's "fg", "cut" or "none" paint slot.
    function slotColor(slot: string): color {
        return slot === "fg" ? root.color : slot === "cut" ? root.surface : "transparent";
    }

    implicitWidth: root.grid.w
    implicitHeight: root.grid.h
    onNameChanged: {
        if (root.name !== "" && !IconData.has(root.name))
            console.warn(Log.components, "unknown icon '" + root.name + "', drawing the generic app icon");
    }

    // The grid-sized canvas, scaled to fit the item and centred, like preserveAspectRatio's
    // default. Stroke widths scale with it, as in SVG.
    Item {
        id: canvas

        readonly property real fit: Math.min(root.width / root.grid.w, root.height / root.grid.h)

        width: root.grid.w
        height: root.grid.h
        x: (root.width - root.grid.w * canvas.fit) / 2
        y: (root.height - root.grid.h * canvas.fit) / 2
        transform: Scale {
            xScale: canvas.fit
            yScale: canvas.fit
        }

        Repeater {
            model: IconData.shapes(root.resolvedName)

            delegate: Shape {
                id: part

                required property var modelData

                anchors.fill: parent
                // The curve renderer antialiases on the GPU without multisampling.
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: root.slotColor(part.modelData.fill)
                    // SVG's default fill rule.
                    fillRule: ShapePath.WindingFill
                    strokeColor: root.slotColor(part.modelData.stroke)
                    // A negative width draws no stroke at all.
                    strokeWidth: part.modelData.stroke === "none" ? -1 : part.modelData.width
                    capStyle: part.modelData.cap === "round" ? ShapePath.RoundCap : part.modelData.cap === "square" ? ShapePath.SquareCap : ShapePath.FlatCap
                    joinStyle: part.modelData.join === "round" ? ShapePath.RoundJoin : part.modelData.join === "bevel" ? ShapePath.BevelJoin : ShapePath.MiterJoin
                    miterLimit: part.modelData.miterLimit
                    strokeStyle: part.modelData.dash.length > 0 ? ShapePath.DashLine : ShapePath.SolidLine
                    dashPattern: part.modelData.dash

                    PathSvg {
                        path: part.modelData.d
                    }
                }
            }
        }
    }
}
