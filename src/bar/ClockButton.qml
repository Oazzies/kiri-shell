import QtQuick
import qs.components
import qs.services
import qs.theme

// ClockButton: the time in the middle of the top bar, between two chevrons, as in
// design/Main.dc.html. Clicking it will open the calendar in Phase 4; until then it only
// shows the time and doesn't react to the pointer.
BarButton {
    id: root

    label: qsTr("Calendar, %1").arg(Time.clockText)
    interactive: false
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
