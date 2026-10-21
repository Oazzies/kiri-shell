import QtQuick
import Quickshell
import qs.components
import qs.theme

// DockButton: how one dock item looks (`.app` in design/Main.dc.html): a 48 px tile that
// tints on hover, an icon that dips to 92 % while pressed, and the indicator bar left of it,
// short for a running app and tall for the focused one. It shows either one of Greige's own
// icons or an app's theme icon. It only draws and reports clicks; DockItem decides what
// they do.
Item {
    id: root

    /// What the indicator bar shows.
    enum Indicator {
        Idle,
        Running,
        Focused
    }

    /// Name of one of Greige's icons (theme/IconData.js); wins over `themeIcon`.
    property string icon
    /// The app's icon name or path from its desktop entry, used when `icon` is empty.
    property string themeIcon
    /// The name shown in the tooltip and to screen readers.
    property string label
    /// Which indicator to draw (DockButton.Idle, Running or Focused).
    property int indicator: DockButton.Idle
    /// False draws the item greyed out and ignores clicks (features of later phases).
    property bool available: true
    /// True while the pointer is over the item.
    readonly property bool hovered: mouse.containsMouse
    /// The tile, for placing menus and telling the compositor where the item is.
    readonly property Item tile: tileRect

    /// Theme icons that can be found, as an image path, or "" to fall back to the app icon.
    readonly property string themeIconSource: {
        if (root.icon !== "" || root.themeIcon === "")
            return "";
        if (root.themeIcon.startsWith("/"))
            return "file://" + root.themeIcon;
        return Quickshell.hasThemeIcon(root.themeIcon) ? Quickshell.iconPath(root.themeIcon) : "";
    }

    /// Emitted on a left click.
    signal clicked
    /// Emitted on a right click, with the pointer position inside the tile.
    signal menuRequested(real x, real y)

    implicitWidth: Tokens.dockButtonSize
    implicitHeight: Tokens.dockButtonSize
    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Rectangle {
        id: tileRect

        anchors.fill: parent
        radius: Tokens.radiusTile
        color: root.hovered && root.available ? Tokens.hover : Tokens.hoverClear

        Behavior on color {
            ColorAnimation {
                duration: Tokens.durationInstant
            }
        }

        Item {
            anchors.centerIn: parent
            width: Tokens.dockIconSize
            height: Tokens.dockIconSize
            scale: mouse.pressed && root.available ? Tokens.motionPressScale : 1

            Behavior on scale {
                NumberAnimation {
                    duration: Tokens.durationInstant
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Tokens.easeMove
                }
            }

            Icon {
                anchors.fill: parent
                visible: root.themeIconSource === ""
                name: root.icon !== "" ? root.icon : "app"
                // Greyed with a colour, as the bar greys its widgets (see Icon.qml on why not
                // opacity).
                color: root.available ? Tokens.ink : Tokens.controlDisabledText
                // The tile's colour as it shows over the dock, mid-fade included, so the
                // cut-out glyph stays opaque.
                surface: Qt.tint(Tokens.panel, tileRect.color)
            }

            Image {
                anchors.fill: parent
                visible: root.themeIconSource !== ""
                source: root.themeIconSource
                opacity: root.available ? 1 : Tokens.disabledOpacity
                sourceSize: Qt.size(width, height)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }
    }

    Rectangle {
        x: -Tokens.dockIndicatorOffset
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.dockIndicatorWidth
        height: root.indicator === DockButton.Focused ? Tokens.dockIndicatorActive : Tokens.dockIndicatorRunning
        radius: Tokens.dockIndicatorRadius
        color: Tokens.text
        visible: root.indicator !== DockButton.Idle

        Behavior on height {
            NumberAnimation {
                duration: Tokens.durationInstant
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Tokens.easeMove
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: event => {
            if (!root.available)
                return;
            if (event.button === Qt.RightButton)
                root.menuRequested(event.x, event.y);
            else
                root.clicked();
        }
    }

    Tooltip {
        target: tileRect
        text: root.available ? root.label : root.label + " · " + qsTr("coming soon")
        shown: root.hovered
        edge: Edges.Right
    }
}
