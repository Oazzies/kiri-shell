pragma Singleton

import QtQuick
import Quickshell

// Time: the current time for the shell's clocks. It ticks once a minute, on the minute
// (Quickshell's SystemClock at minute precision), so nothing wakes the shell in between.
Singleton {
    id: root

    /// The current date and time, updated on each minute.
    readonly property date now: clock.date
    /// The time as the bar shows it: 24-hour "HH:mm", as in design/Main.dc.html.
    readonly property string clockText: Qt.formatTime(clock.date, "HH:mm")

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
}
