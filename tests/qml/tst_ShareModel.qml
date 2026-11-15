// Unit tests for src/services/ShareModel.js: the output list from the portal, where an
// answer may be written, and the card labels. Made-up names and paths only.
import QtQuick
import QtTest
import "../../src/services/ShareModel.js" as ShareModel

TestCase {
    function test_names() {
        compare(ShareModel.names("DP-3\nHDMI-A-1\n"), ["DP-3", "HDMI-A-1"]);
        compare(ShareModel.names(" DP-3 \r\n\n\nDP-3\nHDMI-A-1"), ["DP-3", "HDMI-A-1"]);
        compare(ShareModel.names(""), []);
        compare(ShareModel.names(undefined), []);
    }

    function test_replyAllowed_data() {
        return [
            {
                "tag": "inside",
                "path": "/run/user/1000/kiri-shell/share.Ab12",
                "ok": true
            },
            {
                "tag": "trailing slash on the folder",
                "path": "/run/user/1000/kiri-shell/share.x",
                "dir": "/run/user/1000/kiri-shell/",
                "ok": true
            },
            {
                "tag": "the folder itself",
                "path": "/run/user/1000/kiri-shell/",
                "ok": false
            },
            {
                "tag": "a subfolder",
                "path": "/run/user/1000/kiri-shell/a/b",
                "ok": false
            },
            {
                "tag": "climbing out",
                "path": "/run/user/1000/kiri-shell/../x",
                "ok": false
            },
            {
                "tag": "dots",
                "path": "/run/user/1000/kiri-shell/..",
                "ok": false
            },
            {
                "tag": "elsewhere",
                "path": "/home/me/.bashrc",
                "ok": false
            },
            {
                "tag": "a lookalike folder",
                "path": "/run/user/1000/kiri-shell-x/share",
                "ok": false
            },
            {
                "tag": "no runtime folder",
                "path": "/kiri-shell/share",
                "dir": "",
                "ok": false
            },
            {
                "tag": "empty",
                "path": "",
                "ok": false
            }
        ];
    }

    function test_replyAllowed(data) {
        compare(ShareModel.replyAllowed(data.path, data.dir ?? "/run/user/1000/kiri-shell"), data.ok);
    }

    function test_shareFolder() {
        compare(ShareModel.shareFolder("", "/run/user/1000"), "/run/user/1000/kiri-shell");
        compare(ShareModel.shareFolder(undefined, "/run/user/1000/"), "/run/user/1000/kiri-shell");
        compare(ShareModel.shareFolder("/tmp/dev/runtime/", "/run/user/1000"), "/tmp/dev/runtime");
        compare(ShareModel.shareFolder("relative", "/run/user/1000"), "/run/user/1000/kiri-shell");
        compare(ShareModel.shareFolder("", "relative"), "");
        compare(ShareModel.shareFolder("", ""), "");
    }

    function test_present() {
        compare(ShareModel.present(["HDMI-A-1", "X-9", "DP-3"], ["DP-3", "HDMI-A-1"]), ["HDMI-A-1", "DP-3"]);
        compare(ShareModel.present(["X-9"], ["DP-3"]), []);
    }

    function test_keyScreen() {
        compare(ShareModel.keyScreen(["DP-3", "HDMI-A-1"], "HDMI-A-1"), "HDMI-A-1");
        compare(ShareModel.keyScreen(["DP-3", "HDMI-A-1"], "X-9"), "DP-3");
        compare(ShareModel.keyScreen(["DP-3"], ""), "DP-3");
        compare(ShareModel.keyScreen([], "DP-3"), "");
    }

    function test_writeFailure() {
        compare(ShareModel.writeFailure(124, ""), "the picker script stopped waiting");
        compare(ShareModel.writeFailure(3, ""), "the answer path isn't a pipe");
        compare(ShareModel.writeFailure(1, "sh: no space left"), "sh: no space left");
        compare(ShareModel.writeFailure(2, ""), "exit 2");
    }

    function test_sizeLabel() {
        compare(ShareModel.sizeLabel(2560, 1440, 1), "2560 × 1440");
        compare(ShareModel.sizeLabel(1280, 720, 2), "2560 × 1440");
        compare(ShareModel.sizeLabel(1707, 960, 1.5), "2561 × 1440");
        compare(ShareModel.sizeLabel(1920, 1080, 0), "1920 × 1080");
    }

    name: "ShareModel"
}
