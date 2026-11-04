// Unit tests for src/services/StateModel.js: reading and writing the shell's state file.
import QtQuick
import QtTest
import "../../src/services/StateModel.js" as StateModel

TestCase {
    function test_defaultsAreOff() {
        compare(StateModel.defaults(), {
            "doNotDisturb": false,
            "nightLight": false
        });
    }

    function test_roundTrip() {
        const state = {
            "doNotDisturb": true,
            "nightLight": false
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

    function test_serializeHasTheVersion() {
        compare(JSON.parse(StateModel.serialize(StateModel.defaults())).version, 1);
    }

    name: "StateModel"
}
