import QtQuick
import qs.theme

// SettingsNote: a paragraph on a Settings page, for state that has no control (what's
// connected, why a setting is unavailable).
Text {
    width: parent ? parent.width : implicitWidth
    topPadding: Tokens.settingsRowPaddingY
    bottomPadding: Tokens.settingsRowPaddingY
    wrapMode: Text.Wrap
    color: Tokens.inkSoft
    font.family: Tokens.fontUi
    font.pixelSize: Tokens.fontSizeBody
}
