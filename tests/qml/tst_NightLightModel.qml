// Unit tests for src/services/NightLightModel.js: the night light's schedule.
import QtQuick
import QtTest
import "../../src/services/NightLightModel.js" as NightLightModel

TestCase {
    function test_minutes() {
        compare(NightLightModel.minutes("00:00"), 0);
        compare(NightLightModel.minutes("07:30"), 450);
        compare(NightLightModel.minutes("23:59"), 1439);
    }

    function test_acrossMidnight() {
        const m = NightLightModel.minutes;
        verify(NightLightModel.isNight(m("20:00"), "20:00", "07:00"));
        verify(NightLightModel.isNight(m("23:30"), "20:00", "07:00"));
        verify(NightLightModel.isNight(m("03:00"), "20:00", "07:00"));
        verify(!NightLightModel.isNight(m("07:00"), "20:00", "07:00"));
        verify(!NightLightModel.isNight(m("12:00"), "20:00", "07:00"));
    }

    function test_withinOneDay() {
        const m = NightLightModel.minutes;
        verify(NightLightModel.isNight(m("14:00"), "13:00", "15:00"));
        verify(!NightLightModel.isNight(m("15:00"), "13:00", "15:00"));
        verify(!NightLightModel.isNight(m("02:00"), "13:00", "15:00"));
    }

    function test_subtitle() {
        compare(NightLightModel.subtitle(false, true, "20:00", "07:00"), "From 20:00");
        compare(NightLightModel.subtitle(true, false, "20:00", "07:00"), "From 20:00");
        compare(NightLightModel.subtitle(true, true, "20:00", "07:00"), "Until 07:00");
    }

    function test_wlsunsetArgs() {
        compare(NightLightModel.wlsunsetArgs("20:00", "07:00", 4000), ["-s", "20:00", "-S", "07:00", "-t", "4000"]);
    }

    name: "NightLightModel"
}
