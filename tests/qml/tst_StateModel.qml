// Unit tests for src/services/StateModel.js: reading and writing the shell's state file.
// Made-up app IDs only.
import QtQuick
import QtTest
import "../../src/services/StateModel.js" as StateModel

TestCase {
    function test_defaultsAreOff() {
        compare(StateModel.defaults(), {
            "doNotDisturb": false,
            "nightLight": false,
            "dusk": false,
            "appIconStyle": "",
            "appIconStyleConfig": "",
            "locked": false,
            "lockedBoot": "",
            "recentApps": [],
            "pinnedApps": []
        });
    }

    function test_appIconStyleSwitch() {
        compare(StateModel.parse('{ "version": 1, "appIconStyle": "apps" }').state.appIconStyle, "apps");
        const bad = StateModel.parse('{ "appIconStyle": "own" }');
        compare(bad.state.appIconStyle, "", "a bad value follows the config");
        compare(bad.warnings.length, 1);
        compare(bad.warnings[0].key, "appIconStyle");
        compare(StateModel.parse('{ "appIconStyleConfig": 1 }').warnings[0].key, "appIconStyleConfig");
    }

    function test_duskSwitch() {
        compare(StateModel.parse('{ "version": 1, "dusk": true }').state.dusk, true);
        const bad = StateModel.parse('{ "dusk": "dark" }');
        compare(bad.state.dusk, false, "a bad value falls back to Kiri");
        compare(bad.warnings.length, 1);
        compare(bad.warnings[0].key, "dusk");
    }

    function test_roundTrip() {
        const state = {
            "doNotDisturb": true,
            "nightLight": false,
            "dusk": true,
            "appIconStyle": "kiri",
            "appIconStyleConfig": "apps",
            "locked": true,
            "lockedBoot": "0c2d9f8e-1b6a-4c4e-9a53-2f1e7d6c5b4a",
            "recentApps": ["org.example.Two", "org.example.One"],
            "pinnedApps": ["firefox", "org.kde.dolphin"]
        };
        const result = StateModel.parse(StateModel.serialize(state));
        compare(result.state, state);
        compare(result.warnings.length, 0);
    }

    function test_missingKeysKeepDefaults() {
        const result = StateModel.parse('{ "version": 1, "nightLight": true }');
        compare(result.state.nightLight, true);
        compare(result.state.doNotDisturb, false);
        compare(result.warnings.length, 0);
    }

    function test_badValueFallsBackWithItsKey() {
        const result = StateModel.parse('{ "doNotDisturb": "yes", "nightLight": true }');
        compare(result.state.doNotDisturb, false);
        compare(result.state.nightLight, true, "the good value is kept");
        compare(result.warnings.length, 1);
        compare(result.warnings[0].key, "doNotDisturb");
    }

    function test_malformedFileGivesDefaults() {
        for (const text of ["", "{", "[]", "null", "42"]) {
            const result = StateModel.parse(text);
            compare(result.state, StateModel.defaults(), text);
            compare(result.warnings.length, 1, text);
            compare(result.warnings[0].key, "", text);
        }
    }

    function test_unknownVersionWarnsAndReads() {
        const result = StateModel.parse('{ "version": 7, "doNotDisturb": true }');
        compare(result.state.doNotDisturb, true);
        compare(result.warnings[0].key, "version");
    }

    function test_lockedFromAnOlderFile() {
        // A file from before the lock screen has no "locked": the screen isn't locked.
        const result = StateModel.parse('{ "version": 1, "doNotDisturb": true }');
        compare(result.state.locked, false);
        compare(result.warnings.length, 0);
        compare(result.state.lockedBoot, "");
        compare(StateModel.parse('{ "locked": "yes" }').warnings[0].key, "locked");
        compare(StateModel.parse('{ "lockedBoot": "../etc" }').warnings[0].key, "lockedBoot");
        compare(StateModel.parse('{ "lockedBoot": 7 }').state.lockedBoot, "");
    }

    function test_pinnedApps() {
        let result = StateModel.parse('{ "pinnedApps": ["firefox", "", "steam", 3, "firefox", null] }');
        compare(result.state.pinnedApps, ["firefox", "steam"], "blanks, non-strings and repeats are dropped, order kept");
        compare(result.warnings.length, 0);
        result = StateModel.parse('{ "pinnedApps": {} }');
        compare(result.state.pinnedApps, []);
        compare(result.warnings[0].key, "pinnedApps");
        const many = [];
        for (let i = 0; i < 40; i++)
            many.push("app" + i);
        result = StateModel.parse(JSON.stringify({
            "pinnedApps": many
        }));
        compare(result.state.pinnedApps.length, StateModel.PINNED_LIMIT, "capped");
        compare(result.state.pinnedApps[0], "app0", "the first pins are kept");
        compare(JSON.parse(StateModel.serialize({})).pinnedApps, []);
    }

    function test_recentApps() {
        let result = StateModel.parse('{ "recentApps": ["a", "", "b", 3, "a", null] }');
        compare(result.state.recentApps, ["a", "b"], "blanks, non-strings and repeats are dropped");
        compare(result.warnings.length, 0);
        result = StateModel.parse('{ "recentApps": "a" }');
        compare(result.state.recentApps, []);
        compare(result.warnings[0].key, "recentApps");
        const many = [];
        for (let i = 0; i < 40; i++)
            many.push("app" + i);
        result = StateModel.parse(JSON.stringify({
            "recentApps": many
        }));
        compare(result.state.recentApps.length, 20, "capped");
        compare(JSON.parse(StateModel.serialize({
            "recentApps": undefined
        })).recentApps, []);
    }

    function test_serializeHasTheVersion() {
        compare(JSON.parse(StateModel.serialize(StateModel.defaults())).version, 1);
    }

    name: "StateModel"
}
