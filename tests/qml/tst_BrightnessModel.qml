// Unit tests for src/services/BrightnessModel.js: ddcutil output and coalesced writes.
import QtQuick
import QtTest
import "../../src/services/BrightnessModel.js" as BrightnessModel

TestCase {
    readonly property string detectTwo: "Display 1\n   I2C bus:          /dev/i2c-4\n   DRM connector:    card1-DP-2\n   drm_connector_id: 783\n   Monitor:          GBT:GS27Q:23372B000297\n\nDisplay 2\n   I2C bus:          /dev/i2c-5\n   DRM connector:    card1-DP-3\n   drm_connector_id: 787\n   Monitor:          DEL:DELL S3221QS:D4DWTB3\n\n"

    function test_detectTwoMonitors() {
        compare(BrightnessModel.parseDetect(detectTwo), [
            {
                "bus": 4,
                "connector": "DP-2"
            },
            {
                "bus": 5,
                "connector": "DP-3"
            }
        ]);
    }

    function test_detectLeavesOutInvalidDisplays() {
        const text = "Invalid display\n   I2C bus:          /dev/i2c-7\n   DRM connector:    card1-HDMI-A-1\n\n" + detectTwo;
        compare(BrightnessModel.parseDetect(text).map(d => d.bus), [4, 5]);
    }

    function test_detectNothing() {
        compare(BrightnessModel.parseDetect(""), []);
        compare(BrightnessModel.parseDetect("No displays found.\n"), []);
    }

    function test_getvcp() {
        compare(BrightnessModel.parseGetvcp("VCP 10 C 70 100\n"), {
            "current": 70,
            "maximum": 100
        });
        compare(BrightnessModel.parseGetvcp("Display not found\n"), null);
        compare(BrightnessModel.parseGetvcp("VCP 10 C 5 0\n"), null, "a zero maximum is no answer");
    }

    function test_toValue() {
        compare(BrightnessModel.toValue(0.7, 100), 70);
        compare(BrightnessModel.toValue(0.5, 255), 128);
        compare(BrightnessModel.toValue(1.4, 100), 100);
        compare(BrightnessModel.toValue(-1, 100), 0);
    }

    function test_writesCoalesce() {
        let slot = {
            "busy": false,
            "pending": null
        };
        let r = BrightnessModel.request(slot, 10);
        compare(r.send, 10, "an idle monitor writes at once");
        r = BrightnessModel.request(r.slot, 20);
        compare(r.send, null, "one write at a time");
        r = BrightnessModel.request(r.slot, 30);
        compare(r.slot.pending, 30, "the latest value waits");
        r = BrightnessModel.finished(r.slot);
        compare(r.send, 30, "and goes when the write ends; 20 is skipped");
        r = BrightnessModel.finished(r.slot);
        compare(r.send, null);
        compare(r.slot.busy, false);
    }

    name: "BrightnessModel"
}
