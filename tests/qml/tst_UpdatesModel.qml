// Unit tests for src/services/UpdatesModel.js: reading checkupdates, and what the card names.
import QtQuick
import QtTest
import "../../src/services/UpdatesModel.js" as UpdatesModel

TestCase {
    function named(names) {
        return names.map(n => ({
                    "name": n
                }));
    }

    function test_parse() {
        compare(UpdatesModel.parse("mesa 1:26.0.1-1 -> 1:26.0.2-1\nlinux-cachyos 6.19.1-1 -> 6.19.2-1\n"), [
            {
                "name": "mesa",
                "from": "1:26.0.1-1",
                "to": "1:26.0.2-1"
            },
            {
                "name": "linux-cachyos",
                "from": "6.19.1-1",
                "to": "6.19.2-1"
            }
        ]);
    }

    function test_parseSkipsOtherLines() {
        compare(UpdatesModel.parse(""), []);
        compare(UpdatesModel.parse("==> ERROR: Cannot fetch updates\n\nfoo 1 2\n"), []);
    }

    function test_isKernel() {
        verify(UpdatesModel.isKernel("linux"));
        verify(UpdatesModel.isKernel("linux-cachyos"));
        verify(UpdatesModel.isKernel("linux-cachyos-lts"));
        verify(!UpdatesModel.isKernel("linux-cachyos-headers"));
        verify(!UpdatesModel.isKernel("linux-firmware"));
        verify(!UpdatesModel.isKernel("linux-firmware-nvidia"));
        verify(!UpdatesModel.isKernel("linux-api-headers"));
        verify(!UpdatesModel.isKernel("util-linux"));
    }

    function test_highlightsPreferNotable() {
        compare(UpdatesModel.highlights(named(["zlib", "mesa", "firefox", "linux-cachyos"]), 2), ["linux-cachyos", "mesa"]);
        compare(UpdatesModel.highlights(named(["nvidia-utils", "glibc", "bash"]), 2), ["nvidia-utils", "glibc"]);
    }

    function test_highlightsFallBackToAlphabetical() {
        compare(UpdatesModel.highlights(named(["zlib", "bash", "firefox"]), 2), ["bash", "firefox"]);
        compare(UpdatesModel.highlights(named(["mesa", "zlib", "bash"]), 2), ["mesa", "bash"]);
        compare(UpdatesModel.highlights(named(["bash"]), 2), ["bash"]);
        compare(UpdatesModel.highlights([], 2), []);
    }

    function test_needsRestart() {
        verify(UpdatesModel.needsRestart(named(["firefox", "linux-cachyos"])));
        verify(UpdatesModel.needsRestart(named(["lib32-nvidia-utils"])));
        verify(UpdatesModel.needsRestart(named(["systemd"])));
        verify(UpdatesModel.needsRestart(named(["glibc"])));
        verify(!UpdatesModel.needsRestart(named(["mesa", "firefox", "linux-firmware", "linux-cachyos-headers"])));
        verify(!UpdatesModel.needsRestart([]));
    }

    name: "UpdatesModel"
}
