pragma ComponentBehavior: Bound

import QtQuick
import qs.theme

// SegmentedControl: picks one of a few options, as the theme switch in
// design/Controls.dc.html. The options share the width equally. Left and Right move the
// choice while it has keyboard focus.
Rectangle {
    id: root

    /// The option labels, in order.
    property list<string> options
    /// Index of the chosen option.
    property int currentIndex: 0
    /// Height of each option: the controls design's, unless a surface draws it otherwise.
    property int optionHeight: Tokens.segmentedHeight

    readonly property real cellWidth: (root.width - 2 * Tokens.segmentedPadding - (root.options.length - 1) * Tokens.segmentedGap) / Math.max(1, root.options.length)

    /// Emitted when the user picks an option; the owner updates currentIndex.
    signal activated(int index)

    /// Returns the width of the widest label, in the selected (heavier) weight.
    function widestLabel(): real {
        let widest = 0;
        for (const option of root.options)
            widest = Math.max(widest, metrics.advanceWidth(option));
        return widest;
    }

    implicitHeight: root.optionHeight + 2 * Tokens.segmentedPadding
    implicitWidth: 2 * Tokens.segmentedPadding + (root.options.length - 1) * Tokens.segmentedGap + root.options.length * (root.widestLabel() + 2 * Tokens.buttonPaddingX)
    radius: Tokens.radiusTile
    color: Tokens.segmentedTrack
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.PageTabList
    Keys.onLeftPressed: {
        if (root.currentIndex > 0)
            root.activated(root.currentIndex - 1);
    }
    Keys.onRightPressed: {
        if (root.currentIndex < root.options.length - 1)
            root.activated(root.currentIndex + 1);
    }

    FontMetrics {
        id: metrics

        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBody
        font.weight: Tokens.fontWeightEmphasis
    }

    Row {
        x: Tokens.segmentedPadding
        y: Tokens.segmentedPadding
        spacing: Tokens.segmentedGap

        Repeater {
            model: root.options

            delegate: Rectangle {
                id: option

                required property string modelData
                required property int index
                readonly property bool selected: option.index === root.currentIndex

                width: root.cellWidth
                height: root.optionHeight
                radius: Tokens.radiusControl
                color: option.selected ? Tokens.ink : optionMouse.containsMouse ? Tokens.hover : Tokens.hoverClear
                Accessible.role: Accessible.RadioButton
                Accessible.name: option.modelData
                Accessible.checked: option.selected

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.durationInstant
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: option.modelData
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeBody
                    font.weight: option.selected ? Tokens.fontWeightEmphasis : Font.Normal
                    color: !root.enabled ? Tokens.controlDisabledText : option.selected ? Tokens.popup : Tokens.text
                }

                MouseArea {
                    id: optionMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.enabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activated(option.index)
                }
            }
        }
    }

    FocusRing {
        target: root
    }
}
