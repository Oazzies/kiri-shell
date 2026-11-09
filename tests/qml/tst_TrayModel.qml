// Unit tests for src/services/TrayModel.js: app menu entries turned into Menu.qml entries,
// the back entry of a submenu, mnemonics and tooltips. Made-up entries only.
import QtQuick
import QtTest
import "../../src/services/TrayModel.js" as TrayModel

TestCase {
    function plain(text) {
        return {
            "text": text,
            "isSeparator": false,
            "enabled": true,
            "buttonType": 0,
            "checkState": 0,
            "hasChildren": false
        };
    }

    function test_plainEntry() {
        compare(TrayModel.entry(plain("Open")), {
            "text": "Open",
            "disabled": false,
            "check": "",
            "checked": false,
            "submenu": false
        });
    }

    function test_separator() {
        const e = plain("");
        e.isSeparator = true;
        compare(TrayModel.entry(e), {
            "separator": true
        });
    }

    function test_marksAndState() {
        const box = plain("Start with the session");
        box.buttonType = 1;
        box.checkState = 2;
        compare(TrayModel.entry(box).check, "checkbox");
        verify(TrayModel.entry(box).checked);
        box.checkState = 1;
        verify(!TrayModel.entry(box).checked, "partly checked is drawn unchecked");
        const radio = plain("Balanced");
        radio.buttonType = 2;
        compare(TrayModel.entry(radio).check, "radio");
        const off = plain("Not now");
        off.enabled = false;
        verify(TrayModel.entry(off).disabled);
        const more = plain("More");
        more.hasChildren = true;
        verify(TrayModel.entry(more).submenu);
    }

    function test_mnemonics() {
        compare(TrayModel.label("_Quit"), "Quit");
        compare(TrayModel.label("Save _As…"), "Save As…");
        compare(TrayModel.label("snake__case"), "snake_case");
        compare(TrayModel.label("a___b"), "a_b");
        compare(TrayModel.label(""), "");
        compare(TrayModel.label(undefined), "");
    }

    function test_entriesTopLevel() {
        const list = TrayModel.entries([plain("A"), plain("B")], false, "Back");
        compare(list.length, 2);
        compare(list[0].text, "A");
        compare(TrayModel.appIndex(1, false), 1);
    }

    function test_entriesInSubmenu() {
        const list = TrayModel.entries([plain("Inner")], true, "Back");
        compare(list.length, 2);
        compare(list[0], {
            "text": "Back",
            "back": true
        });
        compare(list[1].text, "Inner");
        compare(TrayModel.appIndex(1, true), 0);
        compare(TrayModel.appIndex(0, true), -1);
    }

    function test_tooltip() {
        compare(TrayModel.tooltip("Steam", "steam", "steam-id"), "Steam");
        compare(TrayModel.tooltip("", "KDE Connect", "kdeconnect"), "KDE Connect");
        compare(TrayModel.tooltip("", "", "nm-applet"), "nm-applet");
        compare(TrayModel.tooltip("", "", ""), "");
    }

    name: "TrayModel"
}
