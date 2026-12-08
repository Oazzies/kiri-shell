pragma Singleton

import QtQuick
import Quickshell
import "TimeFormat.js" as TimeFormat

// Time: the current time for the shell's clocks. It ticks once a minute, on the minute
// (Quickshell's SystemClock at minute precision), so nothing wakes the shell in between.
Singleton {
    id: root

    /// The current date and time, updated on each minute.
    readonly property date now: clock.date
    /// The time as the bar shows it: 24-hour "HH:mm", as in design/Main.dc.html.
    readonly property string clockText: Qt.formatTime(clock.date, "HH:mm")
    /// The time as the desktop's big clock shows it: "HH.mm", with a dot, as drawn.
    readonly property string desktopTime: TimeFormat.desktopTime(clock.date)
    /// The desktop's date line, such as "Sunday · 06 December", in the system's language.
    readonly property string dateLine: TimeFormat.dateLine(clock.date, root.dateLocale)
    /// The locale for day and month names: the system's language (LC_MESSAGES, LANG), not
    /// its regional date format (LC_TIME).
    readonly property var dateLocale: {
        const name = TimeFormat.localeName(Quickshell.env("LC_ALL"), Quickshell.env("LC_MESSAGES"), Quickshell.env("LANG"));
        return name === "" ? Qt.locale() : Qt.locale(name);
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
}
