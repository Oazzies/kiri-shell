// Unit tests for src/services/TimeFormat.js: the desktop clock's "HH.mm" and the date line
// in the locale's language.
import QtQuick
import QtTest
import "../../src/services/TimeFormat.js" as TimeFormat

TestCase {
    // Sunday 6 December 2026, 15:12, the moment design/Main.dc.html draws.
    readonly property date drawn: new Date(2026, 11, 6, 15, 12)

    function test_clockUsesADot() {
        compare(TimeFormat.desktopTime(drawn), "15.12");
    }

    function test_clockPadsAndUses24Hours() {
        compare(TimeFormat.desktopTime(new Date(2026, 0, 1, 7, 5)), "07.05");
        compare(TimeFormat.desktopTime(new Date(2026, 0, 1, 23, 59)), "23.59");
        compare(TimeFormat.desktopTime(new Date(2026, 0, 1, 0, 0)), "00.00");
    }

    function test_dateLineEnglish() {
        compare(TimeFormat.dateLine(drawn, Qt.locale("en_US")), "Sunday · 06 December");
    }

    function test_dateLineDutch() {
        compare(TimeFormat.dateLine(drawn, Qt.locale("nl_NL")), "zondag · 06 december");
    }

    function test_dateLinePadsTheDay() {
        compare(TimeFormat.dateLine(new Date(2026, 2, 1), Qt.locale("en_US")), "Sunday · 01 March");
    }

    function test_localeNamePrecedence() {
        compare(TimeFormat.localeName("", "nl_NL.UTF-8", "en_US.UTF-8"), "nl_NL", "LC_MESSAGES over LANG");
        compare(TimeFormat.localeName("", undefined, "en_US.UTF-8"), "en_US", "the owner's machine: LANG, whatever LC_TIME says");
        compare(TimeFormat.localeName("de_DE.UTF-8", "nl_NL.UTF-8", "en_US.UTF-8"), "de_DE", "LC_ALL over all");
        compare(TimeFormat.localeName(undefined, undefined, "en_GB.UTF-8"), "en_GB", "LANG last");
        compare(TimeFormat.localeName("", "", ""), "", "nothing set");
    }

    function test_localeNameStripsEncodingAndModifier() {
        compare(TimeFormat.localeName("", "nl_NL.UTF-8@euro", ""), "nl_NL");
        compare(TimeFormat.localeName("", "nl_NL@euro", ""), "nl_NL");
    }

    function test_localeNameKeepsTheCLocale() {
        // LC_MESSAGES=C wins over LANG, as in POSIX, rather than falling back to LANG's language.
        compare(TimeFormat.localeName("", "C", "nl_NL.UTF-8"), "C");
        compare(TimeFormat.localeName("C", "nl_NL.UTF-8", ""), "C");
        compare(TimeFormat.localeName("", "POSIX", ""), "C");
        compare(TimeFormat.localeName("C.UTF-8", "", ""), "C");
    }

    function test_dateLineInTheCLocale() {
        compare(TimeFormat.dateLine(drawn, Qt.locale("C")), "Sunday · 06 December");
    }

    name: "TimeFormat"
}
