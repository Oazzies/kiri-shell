import QtQuick
import qs.theme

// SettingsHeading: a section heading inside a Settings page ("Night light"), with the
// section gap above it.
Item {
    id: root

    /// The heading's text.
    property string text

    width: parent ? parent.width : implicitWidth
    implicitHeight: Tokens.settingsSectionGap + label.implicitHeight

    Text {
        id: label

        anchors.bottom: parent.bottom
        width: root.width
        text: root.text
        color: Tokens.inkSoft
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeCaption
        font.weight: Tokens.fontWeightEmphasis
        font.capitalization: Font.AllUppercase
        Accessible.role: Accessible.Heading
    }
}
