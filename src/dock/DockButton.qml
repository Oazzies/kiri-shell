import QtQuick
import Quickshell
import qs.components
import qs.theme

// DockButton: how one dock item looks (`.app` in design/Main.dc.html): a 48 px tile that
// tints on hover, an icon that dips to 92 % while pressed, and the indicator bar left of it,
// short for a running app and tall for the focused one. It shows the app's logo in Kiri's
// style (AppIcon), or one of Kiri's icons for the dock's own buttons. It only draws and
// reports clicks; DockItem decides what they do.
Item {
    id: root

    /// What the indicator bar shows.
    enum Indicator {
        Idle,
        Running,
        Focused
    }

    /// Name of one of Kiri's icons (theme/IconData.js), for the dock's own buttons; wins
    /// over `themeIcon`.
    property string icon
    /// The app's icon name or path from its desktop entry, used when `icon` is empty.
    property string themeIcon
    /// The app's desktop ID, so config icons.apps can fix its icon.
    property string appId
    /// The app's name, for the initials that stand in for an icon that can't be converted.
    property string appName
    /// The app's desktop entry categories, which pick the shape for its initials.
    property list<string> appCategories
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
                visible: root.icon !== "" || appIcon.missing
                name: root.icon !== "" ? root.icon : "app"
                // Greyed with a colour, as the bar greys its widgets (see Icon.qml on why not
                // opacity).
                color: root.available ? Tokens.ink : Tokens.controlDisabledText
                // The tile's colour as it shows over the dock, mid-fade included, so the
                // cut-out glyph stays opaque.
                surface: Qt.tint(Tokens.panel, tileRect.color)
            }

            AppIcon {
                id: appIcon

                anchors.fill: parent
                visible: root.icon === ""
                source: root.icon === "" ? root.themeIcon : ""
                appId: root.icon === "" ? root.appId : ""
                name: root.icon === "" ? root.appName : ""
                categories: root.appCategories
                available: root.available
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
