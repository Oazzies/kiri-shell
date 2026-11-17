import QtQuick
import qs.components
import qs.services
import qs.theme

// LauncherPopup: the app launcher from design/Launcher.dc.html, which a tap of Super opens
// (services/Launcher.qml has the state). A panel 12 px from the dock and the bar: the search
// field on top, categories on the left, the apps on the right, and the user with Lock,
// Restart and Shut down below. It scales and fades in over the base duration, as
// design/Motion.dc.html draws the launcher. On a screen smaller than the design's panel it
// shrinks to fit. Like the bar popups, it holds the keyboard while open and closes on
// Escape, a click outside or a fullscreen window; Escape first lets go of an armed
// Restart or Shut down. Typing goes to the search field, which has the keyboard on open;
// Tab moves through the field, the categories, the apps and the buttons.
PopupSurface {
    id: root

    /// Internal: the height of the part between the search row and the footer.
    readonly property real middleHeight: inner.height - search.height - 2 * Tokens.launcherSearchPadding - footer.height - 2 * Tokens.borderWidth

    name: "launcher"
    restLeft: Tokens.dockWidth + Tokens.launcherOffset
    restTop: Tokens.launcherOffset
    scales: true
    onShownChanged: {
        if (root.shown) {
            search.clear();
            search.focusField();
        }
    }
    Component.onCompleted: search.focusField()

    Rectangle {
        width: Math.min(Tokens.launcherWidth, root.width - root.restLeft - Tokens.launcherOffset)
        height: Math.min(Tokens.launcherHeight, root.height - 2 * Tokens.launcherOffset)
        radius: Tokens.radiusLauncher
        color: Tokens.popup
        border.width: Tokens.borderWidth
        border.color: Tokens.border
        Accessible.role: Accessible.Pane
        Accessible.name: qsTr("Application launcher")
        Keys.onEscapePressed: event => {
            if (Launcher.armed !== "")
                Launcher.disarm();
            else
                event.accepted = false;
        }

        Item {
            id: inner

            anchors.fill: parent
            anchors.margins: Tokens.borderWidth

            SearchField {
                id: search

                x: Tokens.launcherSearchPadding
                y: Tokens.launcherSearchPadding
                width: inner.width - 2 * Tokens.launcherSearchPadding
                onDownPressed: grid.focusGrid()
            }

            Rectangle {
                id: topLine

                y: search.y + search.height + Tokens.launcherSearchPadding
                width: inner.width
                height: Tokens.borderWidth
                color: Tokens.wallpaper
            }

            CategoryList {
                y: topLine.y + topLine.height
                width: Tokens.launcherCategoryWidth
                height: root.middleHeight
            }

            AppGrid {
                id: grid

                x: Tokens.launcherCategoryWidth
                y: topLine.y + topLine.height
                width: inner.width - Tokens.launcherCategoryWidth
                height: root.middleHeight
                onLeftTop: search.focusField()
                onTyped: text => search.type(text)
            }

            Rectangle {
                y: footer.y - Tokens.borderWidth
                width: inner.width
                height: Tokens.borderWidth
                color: Tokens.wallpaper
            }

            LauncherFooter {
                id: footer

                y: inner.height - footer.height
                width: inner.width
            }
        }
    }
}
