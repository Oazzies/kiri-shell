// Unit tests for src/config/ConfigEdit.js: one key changed in the config file's text, with
// everything else kept, and files that can't be changed refused (ADR 0011).
import QtQuick
import QtTest
import "../../src/config/ConfigEdit.js" as ConfigEdit
import "../../src/config/ConfigSchema.js" as Schema

TestCase {
    function parsed(result) {
        compare(result.error, "");
        return JSON.parse(result.text);
    }

    function test_noFileGetsVersionAndKey() {
        const result = ConfigEdit.set(null, "desktop.sun.visible", false);
        compare(result.changed, true);
        compare(result.text, JSON.stringify({
            "version": Schema.CURRENT_VERSION,
            "desktop": {
                "sun": {
                    "visible": false
                }
            }
        }, null, 2) + "\n");
    }

    function test_emptyFileIsLikeNoFile_data() {
        return [
            {
                "tag": "empty",
                "text": ""
            },
            {
                "tag": "spaces",
                "text": "  \n\t"
            }
        ];
    }

    function test_emptyFileIsLikeNoFile(data) {
        const config = parsed(ConfigEdit.set(data.text, "idle.lockAfter", 0));
        compare(config.idle.lockAfter, 0);
        compare(config.version, Schema.CURRENT_VERSION);
    }

    function test_keepsEverythingElse() {
        const text = '{"version": 2, "idle": {"dimAfter": 0, "lockAfter": 0}, "updates": {"command": ["foot", "-e", "paru"]}, "mystery": [1, 2], "clipboard": {"maxItems": "lots"}}';
        const config = parsed(ConfigEdit.set(text, "idle.suspendAfter", 600));
        compare(config.idle, {
            "dimAfter": 0,
            "lockAfter": 0,
            "suspendAfter": 600
        });
        compare(config.updates.command, ["foot", "-e", "paru"]);
        compare(config.mystery, [1, 2]);
        // An invalid value isn't Settings' to fix.
        compare(config.clipboard.maxItems, "lots");
    }

    function test_keepsKeyOrderAndAppendsNewKeys() {
        const text = '{"version": 2, "motion": {"reduced": true}, "desktop": {"sun": {"color": "#7B8A6E"}}}';
        const result = ConfigEdit.set(text, "desktop.sun.visible", false);
        const config = parsed(result);
        compare(Object.keys(config), ["version", "motion", "desktop"]);
        compare(Object.keys(config.desktop.sun), ["color", "visible"]);
    }

    function test_replacesAValue() {
        const config = parsed(ConfigEdit.set('{"version": 2, "updates": {"interval": 6}}', "updates.interval", 12));
        compare(config.updates.interval, 12);
    }

    function test_unchangedValueIsNotAChange() {
        const result = ConfigEdit.set('{"version": 2, "updates": {"interval": 6}}', "updates.interval", 6);
        compare(result.error, "");
        compare(result.changed, false);
    }

    function test_listsAndNull() {
        let config = parsed(ConfigEdit.set(null, "bar.metrics", ["cpu", "disk"]));
        compare(config.bar.metrics, ["cpu", "disk"]);
        config = parsed(ConfigEdit.set('{"version": 2, "desktop": {"sun": {"color": "#C9783E"}}}', "desktop.sun.color", null));
        compare(config.desktop.sun.color, null);
    }

    function test_valueIsCopied() {
        const metrics = ["cpu"];
        const result = ConfigEdit.set(null, "bar.metrics", metrics);
        metrics.push("ram");
        compare(JSON.parse(result.text).bar.metrics, ["cpu"]);
    }

    function test_addsVersionAtTheFront() {
        const config = parsed(ConfigEdit.set('{"idle": {"lockAfter": 0}}', "idle.dimAfter", 0));
        compare(Object.keys(config)[0], "version");
        compare(config.version, Schema.CURRENT_VERSION);
    }

    function test_byteOrderMark() {
        const config = parsed(ConfigEdit.set("﻿{\"version\": 2}", "motion.reduced", true));
        compare(config.motion.reduced, true);
    }

    function test_olderFileIsMigratedFirst() {
        const config = parsed(ConfigEdit.set('{"version": 1, "dock": {"pinned": ["firefox"]}, "idle": {"lockAfter": 60}}', "motion.reduced", true));
        compare(config.version, Schema.CURRENT_VERSION);
        compare(config.dock, undefined);
        compare(config.idle.lockAfter, 60);
        compare(config.motion.reduced, true);
    }

    function test_refusesFilesItCantChange_data() {
        return [
            {
                "tag": "syntax error",
                "text": '{"version": 2,, }',
                "key": "motion.reduced",
                "says": "isn't valid JSON"
            },
            {
                "tag": "a list",
                "text": "[1, 2]",
                "key": "motion.reduced",
                "says": "isn't a JSON object at its top level"
            },
            {
                "tag": "a string",
                "text": '"hello"',
                "key": "motion.reduced",
                "says": "isn't a JSON object at its top level"
            },
            {
                "tag": "a newer version",
                "text": '{"version": 99, "motion": {"reduced": false}}',
                "key": "motion.reduced",
                "says": "is for a newer Kiri (version 99)"
            },
            {
                "tag": "a value in the way",
                "text": '{"version": 2, "desktop": {"sun": true}}',
                "key": "desktop.sun.visible",
                "says": "has desktop.sun, which isn't an object"
            }
        ];
    }

    function test_refusesFilesItCantChange(data) {
        const result = ConfigEdit.set(data.text, data.key, true);
        compare(result.text, "");
        compare(result.changed, false);
        verify(result.error.indexOf(data.says) >= 0, result.error);
    }

    function test_resetRemovesTheKeyAndEmptyObjects() {
        const text = '{"version": 2, "desktop": {"sun": {"visible": false}}, "idle": {"dimAfter": 0, "lockAfter": 0}}';
        let config = parsed(ConfigEdit.reset(text, "desktop.sun.visible"));
        compare(config.desktop, undefined);
        compare(config.idle.dimAfter, 0);
        config = parsed(ConfigEdit.reset(text, "idle.lockAfter"));
        compare(config.idle, {
            "dimAfter": 0
        });
        compare(config.desktop.sun.visible, false);
    }

    function test_resetOfAMissingKeyChangesNothing() {
        const result = ConfigEdit.reset('{"version": 2, "idle": {"dimAfter": 0}}', "desktop.sun.visible");
        compare(result.error, "");
        compare(result.changed, false);
    }

    function test_resetRefusesABrokenFile() {
        const result = ConfigEdit.reset("{nope", "idle.dimAfter");
        verify(result.error.indexOf("isn't valid JSON") >= 0, result.error);
    }
}
