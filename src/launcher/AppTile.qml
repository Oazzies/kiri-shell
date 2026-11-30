import QtQuick
import qs.components
import qs.services
import qs.theme

// AppTile: one app in the launcher's grid (design/Launcher.dc.html): its icon at 48 px over
// its name. A click starts it. The icon is the app's logo in Kiri's style (AppIcon), as in
// the dock, or Kiri's generic app icon when the app has none.
// The highlighted tile (the best match, or the one the arrow keys reached) shows the hover
// fill, and the focus ring too while the grid has the keyboard.
Rectangle {
    id: root

    /// The app: { id, name, icon, … } from the launcher service.
    required property var modelData
    /// The app's place in the results.
    required property int index
    /// Whether the tile is the highlighted one, the app Enter starts.
    property bool highlighted: false
    /// Whether to draw the focus ring.
    property bool ringed: false
    /// True while the pointer is over the tile.
    readonly property bool hovered: mouse.containsMouse

    radius: Tokens.radiusTile
    color: root.hovered || root.highlighted ? Tokens.hoverOnPopup : Tokens.popup
    Accessible.role: Accessible.Button
    Accessible.name: root.modelData.name
    Accessible.onPressAction: Launcher.launch(root.modelData.id)

    Column {
        anchors.centerIn: parent
        width: root.width
        spacing: Tokens.launcherTileGap

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Tokens.launcherTileIconSize
            height: Tokens.launcherTileIconSize

            Icon {
                anchors.fill: parent
                visible: appIcon.missing
                name: "app"
                color: Tokens.ink
                surface: root.color
            }

            AppIcon {
                id: appIcon

                anchors.fill: parent
                source: root.modelData.icon ?? ""
                appId: root.modelData.id ?? ""
                name: root.modelData.name ?? ""
                categories: root.modelData.categories ?? []
            }
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.modelData.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Tokens.text
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeBody
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Launcher.launch(root.modelData.id)
    }

    FocusRing {
        target: root
        shown: root.ringed
    }
}
