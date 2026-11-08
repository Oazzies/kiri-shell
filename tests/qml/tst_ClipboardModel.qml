// Unit tests for src/services/ClipboardModel.js: reading `cliphist list`, and the popup's
// lines. Made-up entries only.
import QtQuick
import QtTest
import "../../src/services/ClipboardModel.js" as ClipboardModel

TestCase {
    function test_parseText() {
        compare(ClipboardModel.parse("3\tthird\n1\tline one line two\n"), [
            {
                "id": 3,
                "text": "third",
                "binary": null
            },
            {
                "id": 1,
                "text": "line one line two",
                "binary": null
            }
        ]);
    }

    function test_parseKeepsTabsInText() {
        compare(ClipboardModel.parse("7\ta\tb\n")[0].text, "a\tb");
    }

    function test_parseImage() {
        compare(ClipboardModel.parse("2\t[[ binary data 79 B png 20x10 ]]\n")[0], {
            "id": 2,
            "text": "",
            "binary": {
                "size": "79 B",
                "format": "PNG",
                "width": 20,
                "height": 10
            }
        });
    }

    function test_parseOtherData() {
        compare(ClipboardModel.parse("4\t[[ binary data 2 KiB ]]\n")[0].binary, {
            "size": "2 KiB",
            "format": "",
            "width": 0,
            "height": 0
        });
        compare(ClipboardModel.parse("5\t[[ binary data 1.5 MiB pdf ]]\n")[0].binary.format, "PDF");
    }

    function test_parseSkipsBadLines() {
        compare(ClipboardModel.parse(""), []);
        compare(ClipboardModel.parse("no tab here\n\tno id\nx\tnot a number\n"), []);
    }

    function test_label() {
        const words = ["Image", "Data"];
        compare(ClipboardModel.label(ClipboardModel.parse("1\thello\n")[0], ...words), "hello");
        compare(ClipboardModel.label(ClipboardModel.parse("2\t[[ binary data 12 KiB png 100x80 ]]\n")[0], ...words), "Image · PNG · 12 KiB");
        compare(ClipboardModel.label(ClipboardModel.parse("3\t[[ binary data 2 KiB ]]\n")[0], ...words), "Data · 2 KiB");
    }

    name: "ClipboardModel"
}
