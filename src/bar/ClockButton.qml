import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.theme

// ClockButton: the time in the middle of the top bar, between two chevrons, as in
// design/Main.dc.html. Clicking it opens the calendar and notification history under it, or
// closes them.
BarButton {
    id: root

    /// The screen of the bar this clock is on, where the calendar opens.
    required property ShellScreen screen

    label: qsTr("Calendar, %1").arg(Time.clockText)
    onClicked: Popups.toggle("calendar", root.screen, root.mapToItem(null, root.width / 2, 0).x)
    spacing: Tokens.barClockGap
    paddingLeft: Tokens.barClockPaddingX
    paddingRight: Tokens.barClockPaddingX

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.barIconSize
        height: Tokens.barIconSize
        name: "clockChevrons"
        color: root.foreground
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.clockText
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBarClock
        color: root.foreground
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.barIconSize
        height: Tokens.barIconSize
        name: "clockChevrons"
        color: root.foreground
    }
}
