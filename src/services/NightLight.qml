pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "NightLightModel.js" as NightLightModel

// NightLight: warmer screen colours at night, through wlsunset (a small program that sets
// the outputs' colour curves through labwc's gamma control). Switched on, it runs wlsunset
// with the schedule from config.json (nightLight.from, .to, .temperature), which eases warm
// at `from` and back at `to`; switched off, it stops it. The switch is remembered in the
// state file. If wlsunset is missing or exits on its own (an output without gamma control,
// for one), the tile and dock button show it off with the reason, one warning is logged, and
// it isn't restarted until the schedule changes or it's switched on again: a click then
// switches it off (and clears the reason), the next one on, which tries again. The schedule
// maths is in NightLightModel.js.
Singleton {
    id: root

    /// True while the night light is switched on.
    readonly property bool enabled: ShellState.nightLight
    /// True when it's switched on and running: what the tile and dock button show as on.
    readonly property bool active: root.enabled && root.failure === ""
    /// Why the night light can't run, or "" when it can.
    readonly property string problem: root.failure
    /// True when it's switched on and the clock is in the warm part of the schedule.
    readonly property bool night: NightLightModel.isNight(Time.now.getHours() * 60 + Time.now.getMinutes(), Config.nightLightFrom, Config.nightLightTo)
    /// What the tile says under its title ("From 20:00", "Until 07:00").
    readonly property string subtitle: root.problem !== "" ? "Unavailable" : NightLightModel.subtitle(root.enabled, root.night, Config.nightLightFrom, Config.nightLightTo)
    /// True while wlsunset runs.
    readonly property bool running: process.running
    /// Internal: the reason wlsunset stopped, or "".
    property string failure: ""
    /// Internal: wlsunset is being stopped on purpose (switched off, or restarted with a new
    /// schedule), so its exit is no failure.
    property bool stopping: false
    /// Internal: wlsunset's command for the current schedule.
    readonly property list<string> command: ["sh", "-c", "command -v wlsunset >/dev/null || exit 127; exec wlsunset \"$@\"", "sh"].concat(NightLightModel.wlsunsetArgs(Config.nightLightFrom, Config.nightLightTo, Config.nightLightTemperature))

    /// Switches the night light on or off, as its tile and the dock button do. After a
    /// failure it's still switched on, so this switches it off.
    function toggle(): void {
        root.setEnabled(!root.enabled);
    }

    /// Switches the night light on (`on` true) or off. Switching on while it's on after a
    /// failure tries again.
    function setEnabled(on: bool): void {
        if (on === root.enabled) {
            if (on && root.failure !== "")
                root.apply();
            return;
        }
        ShellState.setNightLight(on);
    }

    // Starts or stops wlsunset to match the switch and schedule. A running one is stopped
    // first; once it has exited, the new one starts.
    function apply(): void {
        root.failure = "";
        if (process.running) {
            root.stopping = true;
            process.running = false;
        } else {
            root.start();
        }
    }

    // Starts wlsunset if it should run and isn't running.
    function start(): void {
        if (!root.enabled || process.running || root.failure !== "")
            return;
        root.stopping = false;
        process.command = root.command;
        process.running = true;
        console.info(Log.nightLight, "on, warm from " + Config.nightLightFrom + " to " + Config.nightLightTo + " at " + Config.nightLightTemperature + " K");
    }

    onEnabledChanged: {
        if (!root.enabled)
            console.info(Log.nightLight, "off");
        root.apply();
    }
    onCommandChanged: {
        if (root.enabled)
            root.apply();
    }
    Component.onCompleted: root.apply()

    Process {
        id: process

        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (root.stopping) {
                root.stopping = false;
                root.start();
                return;
            }
            const reason = code === 127 ? "wlsunset is not installed" : (errors.text.trim().split("\n").pop() || "wlsunset exited (" + code + ")");
            root.failure = reason;
            console.warn(Log.nightLight, "stopped: " + reason);
        }
    }
}
