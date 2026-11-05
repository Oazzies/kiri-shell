// Unit tests for src/services/AudioModel.js: volume limits, steps and change detection.
import QtQuick
import QtTest
import "../../src/services/AudioModel.js" as AudioModel

TestCase {
    function test_clampKeepsZeroToOne() {
        compare(AudioModel.clamp(-0.2), 0);
        compare(AudioModel.clamp(0.4), 0.4);
        compare(AudioModel.clamp(1.3), 1);
        compare(AudioModel.clamp(NaN), 0);
    }

    function test_clampRoundsToWholePercent() {
        compare(AudioModel.clamp(0.589996337890625), 0.59);
    }

    function test_steps() {
        compare(AudioModel.stepped(0.59, 0.05), 0.64);
        compare(AudioModel.stepped(0.59, -0.05), 0.54);
        compare(AudioModel.stepped(0.98, 0.05), 1);
        compare(AudioModel.stepped(0.02, -0.05), 0);
    }

    function test_stepDownFromOverAmplifiedStartsAtFull() {
        compare(AudioModel.stepped(1.4, -0.05), 0.95);
    }

    function test_percent() {
        compare(AudioModel.percent(0.589996337890625), 59);
        compare(AudioModel.percent(1.2), 120);
        compare(AudioModel.percent(-1), 0);
    }

    function test_levelChangeOnSameDevice() {
        verify(AudioModel.isLevelChange({
            "id": 5,
            "volume": 0.5,
            "muted": false
        }, {
            "id": 5,
            "volume": 0.55,
            "muted": false
        }));
        verify(AudioModel.isLevelChange({
            "id": 5,
            "volume": 0.5,
            "muted": false
        }, {
            "id": 5,
            "volume": 0.5,
            "muted": true
        }));
    }

    function test_noLevelChangeOnDeviceSwitchOrAppearance() {
        verify(!AudioModel.isLevelChange({
            "id": 5,
            "volume": 0.5,
            "muted": false
        }, {
            "id": 7,
            "volume": 0.8,
            "muted": false
        }));
        verify(!AudioModel.isLevelChange(null, {
            "id": 5,
            "volume": 0.5,
            "muted": false
        }));
        verify(!AudioModel.isLevelChange({
            "id": 5,
            "volume": 0.5,
            "muted": false
        }, null));
    }

    name: "AudioModel"
}
