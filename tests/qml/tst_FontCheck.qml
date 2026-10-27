// Unit tests for src/services/FontCheck.js: whether the face Qt picked is the one asked for.
import QtQuick
import QtTest
import "../../src/services/FontCheck.js" as FontCheck

TestCase {
    function test_styleNames() {
        compare(FontCheck.styleName(700), "Bold");
        compare(FontCheck.styleName(800), "ExtraBold");
        compare(FontCheck.styleName(450), "");
    }

    function test_theRightFace() {
        verify(FontCheck.matches("Montserrat", 800, "Montserrat", "ExtraBold"));
        verify(FontCheck.matches("Montserrat", 800, "Montserrat", "Extra Bold"), "spaced style name");
    }

    function test_anotherFamily() {
        // What Qt reports for Montserrat ExtraBold when Montserrat isn't installed.
        verify(!FontCheck.matches("Montserrat", 800, "Noto Sans", "Bold"));
    }

    function test_theNearestWeight() {
        // What Qt reports when the family has Bold but no ExtraBold.
        verify(!FontCheck.matches("Montserrat", 800, "Montserrat", "Bold"));
    }

    name: "FontCheck"
}
