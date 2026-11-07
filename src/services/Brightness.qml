pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "BrightnessModel.js" as BrightnessModel

// Brightness: the monitors' brightness, set over DDC/CI (the monitor's own control channel on
// the video cable) with ddcutil, which needs no root on this system. One level drives every
// monitor that answers; it shows the first one's. Monitors are found at start and whenever
// screens are plugged or unplugged; levels are read at start and when quick settings opens
// (refresh()). DDC is slow (about 0.3 s a command), so writes are paced per monitor
// (DdcDisplay.qml). Without ddcutil, or with no monitor that answers, `available` is false
// and the brightness controls hide.
Singleton {
    id: root

    /// True when at least one monitor answers and its level is known.
    readonly property bool available: root.displays.length > 0 && root.displays[0].current >= 0
    /// The brightness, 0 to 1: the first monitor's.
    readonly property real level: root.available ? root.displays[0].current / root.displays[0].maximum : 0
    /// The level in whole percent, as shown.
    readonly property int percent: Math.round(root.level * 100)
    /// Internal: the monitors that answer, as DdcDisplay objects, in ddcutil's order.
    property list<QtObject> displays: []
    /// Internal: the monitors found, as BrightnessModel.parseDetect gives them. A var: a list
    /// of plain objects.
    property var found: []
    /// Internal: screens changed while a search ran, so search again when it ends.
    property bool searchAgain: false
    /// Internal: the last search failed and said so, so the next failure doesn't.
    property bool detectFailed: false

    /// Sets every monitor's brightness to `level`, 0 to 1.
    function setLevel(level: real): void {
        for (const d of root.displays)
            (d as DdcDisplay).write(level);
    }

    /// Reads every monitor's brightness again, such as when quick settings opens: buttons on
    /// the monitor itself change it too.
    function refresh(): void {
        for (const d of root.displays)
            (d as DdcDisplay).read();
    }

    // Looks for monitors that answer.
    function search(): void {
        if (detect.running)
            root.searchAgain = true;
        else
            detect.running = true;
    }

    Connections {
        function onScreensChanged() {
            root.search();
        }

        target: Quickshell
    }

    Process {
        id: detect

        // Through sh, so a missing ddcutil is an exit code (127) rather than a start failure.
        command: ["sh", "-c", "command -v ddcutil >/dev/null || exit 127; exec ddcutil detect --brief"]
        running: true
        stdout: StdioCollector {
            id: detectOut
        }
        stderr: StdioCollector {
            id: detectErr
        }
        onExited: code => {
            if (root.searchAgain) {
                root.searchAgain = false;
                detect.running = true;
                return;
            }
            if (code === 127) {
                console.info(Log.brightness, "ddcutil is not installed; brightness controls are hidden");
                root.found = [];
                return;
            }
            if (code !== 0) {
                // Such as no access to the I2C devices. Said once; a later search that
                // works logs what it found.
                if (!root.detectFailed)
                    console.warn(Log.brightness, "ddcutil detect failed (" + (detectErr.text.trim().split("\n")[0] || "exit " + code) + "); brightness controls are hidden");
                root.detectFailed = true;
                root.found = [];
                return;
            }
            root.detectFailed = false;
            const found = BrightnessModel.parseDetect(detectOut.text);
            if (JSON.stringify(found) === JSON.stringify(root.found))
                return;
            root.found = found;
            console.info(Log.brightness, found.length === 0 ? "no monitor answers DDC/CI; brightness controls are hidden" : "DDC/CI on " + found.map(d => d.connector).join(", "));
        }
    }

    Instantiator {
        model: root.found

        delegate: DdcDisplay {}

        onObjectAdded: (index, object) => {
            const list = Array.from(root.displays);
            list.splice(index, 0, object);
            root.displays = list;
            (object as DdcDisplay).read();
        }
        onObjectRemoved: (index, object) => {
            root.displays = Array.from(root.displays).filter(d => d !== object);
        }
    }
}
