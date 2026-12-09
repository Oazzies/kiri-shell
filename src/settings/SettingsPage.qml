import QtQuick
import qs.theme

// SettingsPage: the frame of one Settings page: its title, then its rows, scrolling when
// they don't fit. A page's rows are its children.
Flickable {
    id: root

    /// The page's title.
    property string title
    /// The page's rows (a page's children go here).
    default property alias rows: column.data

    contentHeight: column.implicitHeight + 2 * Tokens.settingsPagePadding
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: column

        x: Tokens.settingsPagePadding
        y: Tokens.settingsPagePadding
        width: root.width - 2 * Tokens.settingsPagePadding

        Text {
            width: parent.width
            bottomPadding: Tokens.settingsTitleGap
            text: root.title
            color: Tokens.text
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeHeading
            font.weight: Tokens.fontWeightHeading
            Accessible.role: Accessible.Heading
        }
    }
}
