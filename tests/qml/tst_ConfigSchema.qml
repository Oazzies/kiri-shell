// Unit tests for src/config/ConfigSchema.js: defaults, parsing, validation and migration.
// They run under qmltestrunner with no Quickshell, which is why the schema is pure JS.
import QtQuick
import QtTest
import "../../src/config/ConfigSchema.js" as Schema

TestCase {
    function keysOf(warnings) {
        return warnings.map(w => w.key);
    }

    function test_defaults() {
        const config = Schema.defaults();
        compare(config.version, Schema.CURRENT_VERSION);
        compare(config.desktop.sun.visible, true);
        compare(config.desktop.sun.color, null);
    }

    function test_defaultsAreFreshCopies() {
        const a = Schema.defaults();
        a.desktop.sun.visible = false;
        compare(Schema.defaults().desktop.sun.visible, true);
    }

    function test_emptyText_data() {
        return [
            {
                "tag": "empty",
                "text": ""
            },
            {
                "tag": "whitespace",
                "text": "  \n\t "
            },
            {
                "tag": "not a string",
                "text": undefined
            }
        ];
    }

    function test_emptyText(data) {
        const r = Schema.parse(data.text);
        compare(r.config, Schema.defaults());
        compare(r.warnings.length, 1);
        compare(r.warnings[0].key, "");
    }

    function test_malformedJson() {
        const r = Schema.parse("{ \"version\": 1, ");
        compare(r.config, Schema.defaults());
        compare(r.warnings.length, 1);
        verify(r.warnings[0].reason.indexOf("not valid JSON") === 0, r.warnings[0].reason);
    }

    function test_topLevelNotObject_data() {
        return [
            {
                "tag": "array",
                "text": "[1, 2]"
            },
            {
                "tag": "number",
                "text": "42"
            },
            {
                "tag": "null",
                "text": "null"
            }
        ];
    }

    function test_topLevelNotObject(data) {
        const r = Schema.parse(data.text);
        compare(r.config, Schema.defaults());
        compare(keysOf(r.warnings), [""]);
    }

    function test_validRoundTrip() {
        const text = JSON.stringify({
            "version": 1,
            "desktop": {
                "sun": {
                    "visible": false,
                    "color": "#7B8A6E"
                }
            }
        });
        const r = Schema.parse(text);
        compare(r.warnings, []);
        compare(r.config.desktop.sun.visible, false);
        compare(r.config.desktop.sun.color, "#7B8A6E");
        compare(r.config.version, 1);
    }

    function test_onlyVersionGivesDefaults() {
        const r = Schema.parse("{\"version\": 1}");
        compare(r.warnings, []);
        compare(r.config, Schema.defaults());
    }

    function test_wrongTypes() {
        const r = Schema.parse(JSON.stringify({
            "version": 1,
            "desktop": {
                "sun": {
                    "visible": "yes",
                    "color": 12
                }
            }
        }));
        compare(r.config, Schema.defaults());
        compare(keysOf(r.warnings).sort(), ["desktop.sun.color", "desktop.sun.visible"]);
    }

    function test_invalidColour_data() {
        return [
            {
                "tag": "named",
                "value": "red"
            },
            {
                "tag": "short hex",
                "value": "#E24"
            },
            {
                "tag": "no hash",
                "value": "E2473D"
            },
            {
                "tag": "bad digit",
                "value": "#E2473G"
            }
        ];
    }

    function test_invalidColour(data) {
        const r = Schema.parse(JSON.stringify({
            "version": 1,
            "desktop": {
                "sun": {
                    "color": data.value
                }
            }
        }));
        compare(r.config.desktop.sun.color, null);
        compare(keysOf(r.warnings), ["desktop.sun.color"]);
    }

    function test_colourWithAlphaAndNull() {
        let r = Schema.parse("{\"version\":1,\"desktop\":{\"sun\":{\"color\":\"#80E2473D\"}}}");
        compare(r.warnings, []);
        compare(r.config.desktop.sun.color, "#80E2473D");
        r = Schema.parse("{\"version\":1,\"desktop\":{\"sun\":{\"color\":null}}}");
        compare(r.warnings, []);
        compare(r.config.desktop.sun.color, null);
    }

    function test_unknownKeys() {
        const r = Schema.parse(JSON.stringify({
            "version": 1,
            "bar": {
                "height": 40
            },
            "desktop": {
                "sun": {
                    "visble": false
                },
                "clock": true
            }
        }));
        compare(r.config, Schema.defaults());
        compare(keysOf(r.warnings).sort(), ["bar", "desktop.clock", "desktop.sun.visble"]);
    }

    function test_knownBranchWithWrongType() {
        const r = Schema.parse("{\"version\":1,\"desktop\":\"sunny\"}");
        compare(r.config, Schema.defaults());
        compare(keysOf(r.warnings), ["desktop"]);
    }

    function test_missingVersion() {
        const r = Schema.parse("{\"desktop\":{\"sun\":{\"visible\":false}}}");
        compare(keysOf(r.warnings), ["version"]);
        compare(r.config.desktop.sun.visible, false);
        compare(r.config.version, Schema.CURRENT_VERSION);
    }

    function test_invalidVersion_data() {
        return [
            {
                "tag": "zero",
                "value": 0
            },
            {
                "tag": "fraction",
                "value": 1.5
            },
            {
                "tag": "string",
                "value": "1"
            }
        ];
    }

    function test_invalidVersion(data) {
        const r = Schema.parse(JSON.stringify({
            "version": data.value,
            "desktop": {
                "sun": {
                    "visible": false
                }
            }
        }));
        compare(keysOf(r.warnings), ["version"]);
        compare(r.config.desktop.sun.visible, false);
    }

    function test_futureVersionReadsKnownKeys() {
        const r = Schema.parse(JSON.stringify({
            "version": 99,
            "desktop": {
                "sun": {
                    "visible": false
                }
            }
        }));
        compare(keysOf(r.warnings), ["version"]);
        verify(r.warnings[0].reason.indexOf("newer") !== -1, r.warnings[0].reason);
        compare(r.config.desktop.sun.visible, false);
        compare(r.config.version, Schema.CURRENT_VERSION);
    }

    function test_prototypeNamedKeys_data() {
        return ["hasOwnProperty", "__proto__", "constructor", "toString", "valueOf"].map(k => ({
                    "tag": k,
                    "key": k
                }));
    }

    // Keys named after Object.prototype members must be treated like any other unknown key,
    // without losing the valid settings around them.
    function test_prototypeNamedKeys(data) {
        const text = "{\"version\":1,\"" + data.key + "\":1,\"desktop\":{\"sun\":{\"visible\":false}}}";
        const r = Schema.parse(text);
        compare(r.config.desktop.sun.visible, false);
        compare(keysOf(r.warnings), [data.key]);
    }

    function test_leadingByteOrderMark() {
        const r = Schema.parse("﻿{\"version\":1,\"desktop\":{\"sun\":{\"visible\":false}}}");
        compare(r.warnings, []);
        compare(r.config.desktop.sun.visible, false);
    }

    function test_migrateDoesNotModifyInput() {
        const raw = {
            "desktop": {
                "sun": {
                    "visible": false
                }
            }
        };
        Schema.migrate(raw, []);
        compare(raw.version, undefined);
    }

    function test_pinnedDefaults() {
        const pinned = Schema.defaults().dock.pinned;
        compare(pinned.length, 11);
        compare(pinned[0].app, "systemsettings");
        compare(pinned[0].icon, "settings");
        compare(pinned[10].app, "org.kde.spectacle");
    }

    function test_pinnedDefaultsAreFreshCopies() {
        const a = Schema.defaults();
        a.dock.pinned[0].app = "changed";
        a.dock.pinned.pop();
        const b = Schema.defaults();
        compare(b.dock.pinned[0].app, "systemsettings");
        compare(b.dock.pinned.length, 11);
    }

    function test_pinnedValid() {
        const r = Schema.parse("{\"version\":1,\"dock\":{\"pinned\":[{\"app\":\"firefox.desktop\",\"icon\":\"browser\"},{\"app\":\" org.kde.kate \"}]}}");
        compare(r.warnings, []);
        compare(r.config.dock.pinned.length, 2);
        compare(r.config.dock.pinned[0].app, "firefox");
        compare(r.config.dock.pinned[0].icon, "browser");
        compare(r.config.dock.pinned[1].app, "org.kde.kate");
        compare(r.config.dock.pinned[1].icon, null);
    }

    function test_pinnedEmptyListIsAllowed() {
        const r = Schema.parse("{\"version\":1,\"dock\":{\"pinned\":[]}}");
        compare(r.warnings, []);
        compare(r.config.dock.pinned, []);
    }

    function test_pinnedNotAList() {
        const r = Schema.parse("{\"version\":1,\"dock\":{\"pinned\":\"firefox\"}}");
        compare(keysOf(r.warnings), ["dock.pinned"]);
        compare(r.config.dock.pinned.length, 11);
    }

    function test_pinnedBadEntriesAreDropped() {
        const text = "{\"version\":1,\"dock\":{\"pinned\":[" + "\"firefox\"," + "{\"app\":\"\"}," + "{\"app\":\"a\",\"icon\":\"nope\"}," + "{\"app\":\"b\",\"icon\":\"toString\"}," + "{\"app\":\"kate\",\"colour\":1}," + "{\"app\":\"kate.desktop\"}" + "]}}";
        const r = Schema.parse(text);
        compare(keysOf(r.warnings), ["dock.pinned[0]", "dock.pinned[1]", "dock.pinned[2]", "dock.pinned[3]", "dock.pinned[4].colour", "dock.pinned[5]"]);
        compare(r.config.dock.pinned.length, 1);
        compare(r.config.dock.pinned[0].app, "kate");
    }

    function test_nightLightDefaults() {
        const config = Schema.defaults();
        compare(config.nightLight, {
            "from": "20:00",
            "to": "07:00",
            "temperature": 4000
        });
    }

    function test_nightLightValues() {
        const r = Schema.parse("{\"version\":1,\"nightLight\":{\"from\":\"21:30\",\"to\":\"06:15\",\"temperature\":3500}}");
        compare(r.warnings, []);
        compare(r.config.nightLight, {
            "from": "21:30",
            "to": "06:15",
            "temperature": 3500
        });
    }

    function test_nightLightBadValues_data() {
        return [
            {
                "tag": "hour 24",
                "json": "{\"from\":\"24:00\"}",
                "key": "nightLight.from"
            },
            {
                "tag": "no leading zero",
                "json": "{\"to\":\"7:00\"}",
                "key": "nightLight.to"
            },
            {
                "tag": "a number",
                "json": "{\"from\":2000}",
                "key": "nightLight.from"
            },
            {
                "tag": "too warm",
                "json": "{\"temperature\":800}",
                "key": "nightLight.temperature"
            },
            {
                "tag": "not warmer than day",
                "json": "{\"temperature\":6500}",
                "key": "nightLight.temperature"
            },
            {
                "tag": "fraction",
                "json": "{\"temperature\":3500.5}",
                "key": "nightLight.temperature"
            }
        ];
    }

    function test_updatesDefaults() {
        compare(Schema.defaults().updates, {
            "command": ["alacritty", "-e", "arch-update"],
            "interval": 2
        });
    }

    function test_updatesValues() {
        const r = Schema.parse("{\"version\":1,\"updates\":{\"command\":[\"foot\",\"paru\"],\"interval\":6}}");
        compare(r.warnings, []);
        compare(r.config.updates, {
            "command": ["foot", "paru"],
            "interval": 6
        });
    }

    function test_updatesBadValues_data() {
        return [
            {
                "tag": "command as a string",
                "json": "{\"command\":\"alacritty -e arch-update\"}",
                "key": "updates.command"
            },
            {
                "tag": "empty command",
                "json": "{\"command\":[]}",
                "key": "updates.command"
            },
            {
                "tag": "empty word",
                "json": "{\"command\":[\"alacritty\",\"\"]}",
                "key": "updates.command"
            },
            {
                "tag": "interval too short",
                "json": "{\"interval\":0}",
                "key": "updates.interval"
            },
            {
                "tag": "interval too long",
                "json": "{\"interval\":25}",
                "key": "updates.interval"
            },
            {
                "tag": "interval not whole",
                "json": "{\"interval\":1.5}",
                "key": "updates.interval"
            }
        ];
    }

    function test_updatesBadValues(data) {
        const r = Schema.parse("{\"version\":1,\"updates\":" + data.json + "}");
        compare(keysOf(r.warnings), [data.key]);
        compare(r.config.updates, Schema.defaults().updates);
    }

    function test_clipboard() {
        compare(Schema.defaults().clipboard, {
            "maxItems": 100
        });
        compare(Schema.parse("{\"version\":1,\"clipboard\":{\"maxItems\":750}}").config.clipboard.maxItems, 750);
        for (const bad of ["9", "751", "50.5", "\"100\""]) {
            const r = Schema.parse("{\"version\":1,\"clipboard\":{\"maxItems\":" + bad + "}}");
            compare(keysOf(r.warnings), ["clipboard.maxItems"], bad);
            compare(r.config.clipboard.maxItems, 100, bad);
        }
    }

    function test_idle() {
        compare(Schema.defaults().idle, {
            "dimAfter": 300,
            "lockAfter": 600,
            "suspendAfter": 0
        });
        const good = Schema.parse("{\"version\":1,\"idle\":{\"dimAfter\":0,\"lockAfter\":86400,\"suspendAfter\":1800}}");
        compare(good.warnings.length, 0);
        compare(good.config.idle.lockAfter, 86400);
        compare(good.config.idle.suspendAfter, 1800);
        for (const bad of ["-1", "86401", "60.5", "\"300\"", "null"]) {
            const r = Schema.parse("{\"version\":1,\"idle\":{\"lockAfter\":" + bad + "}}");
            compare(keysOf(r.warnings), ["idle.lockAfter"], bad);
            compare(r.config.idle.lockAfter, 600, bad);
        }
    }

    function test_motion() {
        compare(Schema.defaults().motion, {
            "reduced": false
        });
        compare(Schema.parse("{\"version\":1,\"motion\":{\"reduced\":true}}").config.motion.reduced, true);
        for (const bad of ["1", "\"yes\"", "null"]) {
            const r = Schema.parse("{\"version\":1,\"motion\":{\"reduced\":" + bad + "}}");
            compare(keysOf(r.warnings), ["motion.reduced"], bad);
            compare(r.config.motion.reduced, false, bad);
        }
    }

    function test_nightLightBadValues(data) {
        const r = Schema.parse("{\"version\":1,\"nightLight\":" + data.json + "}");
        compare(keysOf(r.warnings), [data.key]);
        compare(r.config.nightLight, Schema.defaults().nightLight);
    }

    function test_nightLightSameTimes() {
        const r = Schema.parse("{\"version\":1,\"nightLight\":{\"from\":\"22:00\",\"to\":\"22:00\"}}");
        compare(keysOf(r.warnings), ["nightLight.to"]);
        compare(r.config.nightLight.from, "20:00");
        compare(r.config.nightLight.to, "07:00");
    }

    name: "ConfigSchema"
}
