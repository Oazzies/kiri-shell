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

    readonly property var words: ({
            "image": "Image",
            "data": "Data",
            "text": "Text",
            "link": "Link"
        })

    function entry(text, binary) {
        return {
            "id": 1,
            "text": text,
            "binary": binary ?? null
        };
    }

    function test_kind() {
        compare(ClipboardModel.kind(entry("hello")), "text");
        compare(ClipboardModel.kind(entry("https://example.com/a?b=c")), "link");
        compare(ClipboardModel.kind(entry("  http://example.com  ")), "link", "around spaces");
        compare(ClipboardModel.kind(entry("see https://example.com")), "text", "more than the address");
        compare(ClipboardModel.kind(entry("", {
            "size": "79 B",
            "format": "PNG",
            "width": 20,
            "height": 10
        })), "image");
        compare(ClipboardModel.kind(entry("", {
            "size": "2 KiB",
            "format": "",
            "width": 0,
            "height": 0
        })), "data");
    }

    function test_titleAndDetail() {
        compare(ClipboardModel.title(entry("hello"), words), "hello");
        compare(ClipboardModel.title(entry("  hello\n"), words), "hello", "without the spaces around it");
        compare(ClipboardModel.detail(entry("hello"), words), "Text");
        compare(ClipboardModel.detail(entry("https://www.example.com:8080/x"), words), "www.example.com");
        compare(ClipboardModel.detail(entry("file:///home/user/a.txt"), words), "Link", "a file address has no host");
        compare(ClipboardModel.detail(entry("https://user:secret@example.com/x"), words), "example.com", "the host, not the user name");
        const image = entry("", {
            "size": "12 KiB",
            "format": "PNG",
            "width": 640,
            "height": 480
        });
        compare(ClipboardModel.title(image, words), "Image");
        compare(ClipboardModel.detail(image, words), "PNG · 640×480 · 12 KiB");
        const data = entry("", {
            "size": "2 KiB",
            "format": "",
            "width": 0,
            "height": 0
        });
        compare(ClipboardModel.title(data, words), "Data");
        compare(ClipboardModel.detail(data, words), "2 KiB");
    }
}
