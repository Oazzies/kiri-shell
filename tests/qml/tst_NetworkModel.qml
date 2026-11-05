// Unit tests for src/services/NetworkModel.js: which network device shows, and what it says.
import QtQuick
import QtTest
import "../../src/services/NetworkModel.js" as NetworkModel

TestCase {
    function dev(kind, connected) {
        return {
            "kind": kind,
            "connected": connected,
            "network": "",
            "hasLink": true
        };
    }

    function test_primaryPrefersConnected() {
        compare(NetworkModel.primary([dev("wifi", false), dev("wired", true)]), 1);
        compare(NetworkModel.primary([dev("wired", false), dev("wifi", true)]), 1);
    }

    function test_primaryPrefersWifiBetweenEquals() {
        compare(NetworkModel.primary([dev("wired", true), dev("wifi", true)]), 1);
        compare(NetworkModel.primary([dev("wired", false), dev("wifi", false)]), 1);
    }

    function test_primaryIgnoresOtherKinds() {
        compare(NetworkModel.primary([]), -1);
        compare(NetworkModel.primary([dev("none", true)]), -1);
        compare(NetworkModel.primary([dev("none", true), dev("wired", false)]), 1);
    }

    function test_noDevice() {
        const d = NetworkModel.describe(null, true, "unknown");
        compare(d.active, false);
        compare(d.subtitle, "No network device");
    }

    function test_wifiConnectedShowsTheNetwork() {
        const w = dev("wifi", true);
        w.network = "Home";
        compare(NetworkModel.describe(w, true, "full"), {
            "title": "Wi-Fi",
            "subtitle": "Home",
            "active": true
        });
    }

    function test_wifiOff() {
        const d = NetworkModel.describe(dev("wifi", false), false, "unknown");
        compare(d.subtitle, "Off");
        compare(d.active, false);
    }

    function test_wired() {
        compare(NetworkModel.describe(dev("wired", true), true, "full").subtitle, "Connected");
        compare(NetworkModel.describe(dev("wired", true), false, "full").title, "Ethernet", "Wi-Fi off doesn't matter");
        const unplugged = dev("wired", false);
        unplugged.hasLink = false;
        compare(NetworkModel.describe(unplugged, true, "none").subtitle, "No cable");
    }

    function test_connectivityProblems() {
        compare(NetworkModel.describe(dev("wired", true), true, "portal").subtitle, "Sign-in needed");
        compare(NetworkModel.describe(dev("wired", true), true, "limited").subtitle, "No internet");
        compare(NetworkModel.describe(dev("wired", true), true, "unknown").subtitle, "Connected");
    }

    name: "NetworkModel"
}
