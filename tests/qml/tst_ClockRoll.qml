// Unit tests for src/desktop/ClockRoll.js: character positions that keep the font's kerning,
// and which characters change from one minute to the next.
import QtQuick
import QtTest
import "../../src/desktop/ClockRoll.js" as ClockRoll

TestCase {
    // A fake font: every character 10 wide, "1" 6 wide, and the pair "7." kerned by -3.
    function advance(s) {
        let width = 0;
        for (let i = 0; i < s.length; i++) {
            width += s[i] === "1" ? 6 : 10;
            if (i > 0 && s[i - 1] === "7" && s[i] === ".")
                width -= 3;
        }
        return width;
    }

    function test_offsetsWithoutKerning() {
        compare(ClockRoll.offsets("22.04", advance), [0, 10, 20, 30, 40]);
    }

    function test_offsetsFollowNarrowCharacters() {
        compare(ClockRoll.offsets("15.12", advance), [0, 6, 16, 26, 32]);
    }

    function test_offsetsKeepKerning() {
        // "." sits 3 closer to the "7" before it, and so does everything after.
        compare(ClockRoll.offsets("17.71", advance), [0, 6, 13, 23, 33]);
    }

    function test_changedMinute() {
        compare(ClockRoll.changed("15.12", "15.13"), [false, false, false, false, true]);
    }

    function test_changedHour() {
        compare(ClockRoll.changed("15.59", "16.00"), [false, true, false, true, true]);
    }

    function test_changedFromNothing() {
        compare(ClockRoll.changed("", "15.12"), [true, true, true, true, true]);
    }

    name: "ClockRoll"
}
