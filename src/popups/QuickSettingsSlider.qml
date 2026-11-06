import QtQuick
import qs.components
import qs.theme

// QuickSettingsSlider: one slider row of quick settings, as design/Popups.dc.html draws it:
// a label, the slider, and its value in percent at the right. It shows the value its owner
// gives it and reports moves, so the service stays the source of truth.
Row {
    id: root

    /// The row's label, such as "Volume".
    property string label
    /// The value, 0 to 1.
    property real value: 0
    /// True draws the label and value softer, such as a muted volume.
    property bool dimmed: false

    /// Emitted with the new value (0 to 1) whenever the user moves the slider.
    signal moved(real value)

    spacing: Tokens.quickSettingsSliderGap

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.quickSettingsSliderLabelWidth
        text: root.label
        elide: Text.ElideRight
        color: root.dimmed ? Tokens.inkSoft : Tokens.text
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBody
    }

    Slider {
        id: slider

        anchors.verticalCenter: parent.verticalCenter
        width: root.width - Tokens.quickSettingsSliderLabelWidth - Tokens.quickSettingsSliderValueWidth - 2 * Tokens.quickSettingsSliderGap
        label: root.label
        value: root.value
        onMoved: value => root.moved(value)
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.quickSettingsSliderValueWidth
        horizontalAlignment: Text.AlignRight
        // While dragging, the value under the knob; brightness answers slowly.
        text: Math.round(slider.shownValue * 100) + "%"
        color: root.dimmed ? Tokens.inkSoft : Tokens.text
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBody
    }
}
