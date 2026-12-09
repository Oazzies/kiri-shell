pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// PageList: the Settings window's page list on the left, drawn as the launcher's category
// list: the chosen page dark. A click chooses one; with the keyboard on the list, Up and
// Down do.
Item {
    id: root

    activeFocusOnTab: true
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Settings pages")
    Keys.onUpPressed: root.step(-1)
    Keys.onDownPressed: root.step(1)

    // Chooses the page `by` places from the current one, stopping at either end.
    function step(by: int): void {
        const ids = Settings.pages.map(p => p.id);
        const at = ids.indexOf(Settings.page);
        Settings.choose(ids[Math.max(0, Math.min(at + by, ids.length - 1))]);
    }

    Column {
        x: Tokens.launcherCategoryPadding
        y: Tokens.launcherCategoryPadding
        width: root.width - Tokens.borderWidth - 2 * Tokens.launcherCategoryPadding
        spacing: Tokens.launcherCategoryGap

        Repeater {
            model: Settings.pages

            delegate: Rectangle {
                id: row

                required property var modelData
                readonly property bool chosen: Settings.page === row.modelData.id

                width: parent.width
                height: Tokens.launcherCategoryHeight
                radius: Tokens.radiusControl
                color: row.chosen ? Tokens.ink : mouse.containsMouse ? Tokens.hoverOnPopup : Tokens.popup
                Accessible.role: Accessible.PageTab
                Accessible.name: row.modelData.title
                Accessible.selected: row.chosen

                Text {
                    x: Tokens.launcherCategoryPaddingX
                    width: row.width - 2 * Tokens.launcherCategoryPaddingX
                    height: row.height
                    verticalAlignment: Text.AlignVCenter
                    text: row.modelData.title
                    elide: Text.ElideRight
                    color: row.chosen ? Tokens.popup : Tokens.text
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeBody
                    font.weight: row.chosen ? Tokens.fontWeightEmphasis : Font.Normal
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Settings.choose(row.modelData.id)
                }

                FocusRing {
                    target: row
                    shown: row.chosen && root.activeFocus
                }
            }
        }
    }

    // The line between the list and the page.
    Rectangle {
        x: root.width - Tokens.borderWidth
        width: Tokens.borderWidth
        height: root.height
        color: Tokens.wallpaper
    }
}
