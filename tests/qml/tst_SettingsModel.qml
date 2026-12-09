// Unit tests for src/services/SettingsModel.js: the Settings window's choices and labels.
import QtQuick
import QtTest
import "../../src/config/ConfigSchema.js" as Schema
import "../../src/services/SettingsModel.js" as Model

TestCase {
    function test_withCurrentKeepsAHandWrittenValue() {
        compare(Model.withCurrent([0, 60, 300], 60), [0, 60, 300]);
        compare(Model.withCurrent([0, 60, 300], 90), [0, 60, 90, 300]);
        compare(Model.withCurrent(["07:00", "20:00"], "06:30"), ["06:30", "07:00", "20:00"]);
    }

    function test_withCurrentDoesNotChangeTheChoices() {
        const choices = [1, 2];
        Model.withCurrent(choices, 3);
        compare(choices, [1, 2]);
    }

    function test_durationLabel_data() {
        return [
            {
                "tag": "never",
                "seconds": 0,
                "label": "Never"
            },
            {
                "tag": "seconds",
                "seconds": 45,
                "label": "45 s"
            },
            {
                "tag": "minutes",
                "seconds": 300,
                "label": "5 min"
            },
            {
                "tag": "an hour",
                "seconds": 3600,
                "label": "1 h"
            },
            {
                "tag": "hour and minutes",
                "seconds": 5400,
                "label": "1 h 30 min"
            }
        ];
    }

    function test_durationLabel(data) {
        compare(Model.durationLabel(data.seconds), data.label);
    }

    function test_intervalLabel() {
        compare(Model.intervalLabel(1), "Every hour");
        compare(Model.intervalLabel(6), "Every 6 hours");
    }

    function test_hours() {
        const list = Model.hours();
        compare(list.length, 24);
        compare(list[0], "00:00");
        compare(list[7], "07:00");
        compare(list[23], "23:00");
    }

    function test_toggleMetricKeepsTheBarsOrder() {
        compare(Model.toggleMetric(["disk", "cpu"], "ram", true), ["cpu", "ram", "disk"]);
        compare(Model.toggleMetric(["cpu", "ram", "gpu", "disk"], "gpu", false), ["cpu", "ram", "disk"]);
        compare(Model.toggleMetric(["cpu"], "cpu", false), []);
    }

    function test_sameList() {
        verify(Model.sameList(["a", "b"], ["a", "b"]));
        verify(!Model.sameList(["a", "b"], ["b", "a"]));
        verify(!Model.sameList(["a"], ["a", "b"]));
    }

    // Every choice must be a value the schema accepts, or choosing it would be refused on
    // the next read.
    function test_choicesAreValid() {
        const keys = {
            "idle.dimAfter": Model.IDLE_CHOICES,
            "clipboard.maxItems": Model.CLIPBOARD_CHOICES,
            "updates.interval": Model.UPDATE_CHOICES,
            "nightLight.temperature": Model.TEMPERATURE_CHOICES,
            "nightLight.from": Model.hours()
        };
        for (const key of Object.keys(keys)) {
            for (const value of keys[key]) {
                const parts = key.split(".");
                const raw = {
                    "version": Schema.CURRENT_VERSION
                };
                raw[parts[0]] = {};
                raw[parts[0]][parts[1]] = value;
                // The night light's start may not equal its end; the page leaves the other
                // end's time out of each list.
                const result = Schema.fromObject(raw).warnings.filter(w => w.key !== "nightLight.to");
                compare(result.length, 0, key + " = " + value);
            }
        }
    }
}
