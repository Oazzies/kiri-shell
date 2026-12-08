import QtQuick
import qs.theme

// BarMetric: one system metric in the top bar (Phase 11a, services/SystemStats.qml): its
// short name over its value, in the network traffic's two-line style, each line one font
// size high. It's as wide as its widest value, so the bar doesn't shift as figures change.
Text {
    id: root

    /// The metric's short name, such as "CPU".
    required property string name
    /// Its value as shown, such as "12%".
    required property string value

    width: Math.max(implicitWidth, widest.width)
    text: root.name + "\n" + root.value
    font.family: Tokens.fontUi
    font.pixelSize: Tokens.barTrafficFontSize
    // CSS line-height 1, as the traffic figures.
    lineHeightMode: Text.FixedHeight
    lineHeight: Tokens.barTrafficFontSize

    TextMetrics {
        id: widest

        // The widest value there is.
        text: "100%"
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.barTrafficFontSize
    }
}
