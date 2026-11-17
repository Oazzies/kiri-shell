pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// CategoryList: the launcher's category column from design/Launcher.dc.html: All, then six
// kinds of app, the chosen one dark. A click chooses one; with the keyboard on the column, Up
// and Down do. Which app goes where is in services/LauncherModel.js.
Item {
    id: root

    activeFocusOnTab: true
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Categories")
    Keys.onUpPressed: root.step(-1)
    Keys.onDownPressed: root.step(1)

    // Chooses the category `by` places from the current one, stopping at either end.
    function step(by: int): void {
        const names = Launcher.categories;
        const at = names.indexOf(Launcher.category);
        Launcher.choose(names[Math.max(0, Math.min(at + by, names.length - 1))]);
    }

    Column {
        x: Tokens.launcherCategoryPadding
        y: Tokens.launcherCategoryPadding
        width: root.width - Tokens.borderWidth - 2 * Tokens.launcherCategoryPadding
        spacing: Tokens.launcherCategoryGap

        Repeater {
            model: Launcher.categories

            delegate: Rectangle {
                id: row

                required property string modelData
                readonly property bool chosen: Launcher.category === row.modelData

                width: parent.width
                height: Tokens.launcherCategoryHeight
                radius: Tokens.radiusControl
                color: row.chosen ? Tokens.ink : mouse.containsMouse ? Tokens.hoverOnPopup : Tokens.popup
                Accessible.role: Accessible.PageTab
                Accessible.name: row.modelData
                Accessible.selected: row.chosen

                Text {
                    x: Tokens.launcherCategoryPaddingX
                    width: row.width - 2 * Tokens.launcherCategoryPaddingX
                    height: row.height
                    verticalAlignment: Text.AlignVCenter
                    text: row.modelData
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
                    onClicked: Launcher.choose(row.modelData)
                }

                FocusRing {
                    target: row
                    shown: row.chosen && root.activeFocus
                }
            }
        }
    }

    // The line between the categories and the apps.
    Rectangle {
        x: root.width - Tokens.borderWidth
        width: Tokens.borderWidth
        height: root.height
        color: Tokens.wallpaper
    }
}
