import QtQuick
import Quickshell.Io
import "BrightnessModel.js" as BrightnessModel

// DdcDisplay: one monitor's brightness over DDC/CI, read and written with ddcutil on its I2C
// bus. services/Brightness.qml makes one per monitor that answers. Writes are paced: one at
// a time, and while one runs only the latest value waits (BrightnessModel.js), so a slider
// drag sends a handful of writes rather than one per step. Reads and writes never overlap
// on the bus: a write asked for during a read waits for it, and that read's value is then
// dropped as older than the write.
QtObject {
    id: root

    /// The monitor as ddcutil found it: { bus, connector } (BrightnessModel.parseDetect).
    required property var modelData
    /// The monitor's I2C bus number.
    readonly property int bus: root.modelData.bus
    /// The monitor's connector name, such as "DP-2".
    readonly property string connector: root.modelData.connector
    /// The brightness value last read or sent, or -1 before the first read answers.
    property int current: -1
    /// The monitor's highest brightness value.
    property int maximum: 100
    /// Internal: the write pacing state, { busy, pending }. A var: a plain object.
    property var slot: ({
            "busy": false,
            "pending": null
        })
    /// Internal: a failure has been logged, so the next one isn't.
    property bool warned: false

    /// Reads the monitor's brightness, unless a read or write is running.
    function read(): void {
        if (!root.slot.busy && !reader.running)
            reader.running = true;
    }

    /// Sets the monitor's brightness to `level`, 0 to 1.
    function write(level: real): void {
        const value = BrightnessModel.toValue(level, root.maximum);
        if (reader.running) {
            // Waits as if a write were running; the read's end sends it.
            root.slot = BrightnessModel.request({
                "busy": true,
                "pending": null
            }, value).slot;
            root.current = value;
            return;
        }
        root.take(BrightnessModel.request(root.slot, value));
    }

    // Applies a pacing step: stores the slot and sends what it says to send.
    function take(step: var): void {
        root.slot = step.slot;
        if (step.send === null)
            return;
        root.current = step.send;
        writer.command = ["ddcutil", "--bus", String(root.bus), "--noverify", "setvcp", "10", String(step.send)];
        writer.running = true;
    }

    // Logs a failure once, until the monitor answers again.
    function fail(what: string, reason: string): void {
        if (!root.warned)
            console.warn(Log.brightness, root.connector + ": " + what + " failed (" + reason.trim().split("\n")[0] + ")");
        root.warned = true;
    }

    property Process reader: Process {
        command: ["ddcutil", "--bus", String(root.bus), "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            id: readOut
        }
        stderr: StdioCollector {
            id: readErr
        }
        onExited: code => {
            const value = code === 0 ? BrightnessModel.parseGetvcp(readOut.text) : null;
            if (value === null) {
                root.fail("reading brightness", readErr.text || readOut.text || ("exit " + code));
                return;
            }
            root.warned = false;
            root.maximum = value.maximum;
            // A write asked for meanwhile is newer than what was read.
            if (!root.slot.busy)
                root.current = value.current;
        }
        // Sends a write that waited for this read, whether the read worked or not.
        onRunningChanged: {
            if (!root.reader.running && root.slot.busy && !root.writer.running)
                root.take(BrightnessModel.finished(root.slot));
        }
    }

    property Process writer: Process {
        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: writeErr
        }
        onExited: code => {
            if (code !== 0)
                root.fail("setting brightness", writeErr.text || ("exit " + code));
            else
                root.warned = false;
            root.take(BrightnessModel.finished(root.slot));
        }
    }
}
