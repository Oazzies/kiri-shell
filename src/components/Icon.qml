import QtQuick
import "../theme/IconData.js" as IconData
import qs.services
import qs.theme

// Icon: draws one icon of Greige's custom set (theme/IconData.js). The drawing becomes an
// SVG document with its colours filled from Tokens, rendered by Qt's own SVG renderer at the
// item's size, so it stays sharp at any scale. An unknown name draws the generic "app" icon
// and logs one warning.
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

    implicitWidth: root.grid.w
    implicitHeight: root.grid.h
    onNameChanged: {
        if (root.name !== "" && !IconData.has(root.name))
            console.warn(Log.shell, "unknown icon '" + root.name + "', drawing the generic app icon");
    }

    // Image's own implicit size follows its source, so it sits inside an Item that has the
    // icon's grid as its implicit size.
    Image {
        anchors.fill: parent
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectFit
        source: "data:image/svg+xml;utf8," + encodeURIComponent(IconData.svg(root.resolvedName, root.color.toString(), root.surface.toString()))
    }
}
