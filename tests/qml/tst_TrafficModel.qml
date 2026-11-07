// Unit tests for src/services/TrafficModel.js: reading /proc/net/dev, the rate, the units.
import QtQuick
import QtTest
import "../../src/services/TrafficModel.js" as TrafficModel

TestCase {
    readonly property string sample: "Inter-|   Receive                                                |  Transmit\n" + " face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n" + "    lo:  123456     100    0    0    0     0          0         0   123456     100    0    0    0     0       0          0\n" + "enp4s0: 57126401477 4000000 0 12 0 0 0 30 1348327948 2000000 0 0 0 0 0 0\n"

    function test_parse() {
        compare(TrafficModel.parse(sample), {
            "lo": {
                "rx": 123456,
                "tx": 123456
            },
            "enp4s0": {
                "rx": 57126401477,
                "tx": 1348327948
            }
        });
    }

    function test_parseSkipsBadLines() {
        compare(TrafficModel.parse(""), {});
        compare(TrafficModel.parse("garbage\nwlan0: 1 2 3\n"), {}, "too few fields");
        compare(TrafficModel.parse("eth0: x 0 0 0 0 0 0 0 5 0 0 0 0 0 0 0\n"), {}, "not a number");
    }

    function test_rate() {
        compare(TrafficModel.rate({
            "rx": 1000,
            "tx": 500
        }, {
            "rx": 3000,
            "tx": 500
        }, 2), {
            "down": 8000,
            "up": 0
        });
    }

    function test_rateNeedsTwoReadings() {
        compare(TrafficModel.rate(null, {
            "rx": 1,
            "tx": 1
        }, 1), null);
        compare(TrafficModel.rate({
            "rx": 1,
            "tx": 1
        }, {
            "rx": 2,
            "tx": 2
        }, 0), null, "no time between them");
    }

    function test_rateAfterReset() {
        compare(TrafficModel.rate({
            "rx": 5000,
            "tx": 5000
        }, {
            "rx": 10,
            "tx": 6000
        }, 1), null);
    }

    function test_format() {
        compare(TrafficModel.format(0), "0.0 b/s");
        compare(TrafficModel.format(12.34), "12.3 b/s");
        compare(TrafficModel.format(640), "640 b/s");
        compare(TrafficModel.format(12345), "12.3 kb/s");
        compare(TrafficModel.format(4500000), "4.5 Mb/s");
        compare(TrafficModel.format(1e9), "1.0 Gb/s");
        compare(TrafficModel.format(99.96), "100 b/s", "rounds up past one decimal");
        compare(TrafficModel.format(999.6), "1.0 kb/s", "steps up rather than 1000");
        compare(TrafficModel.format(5e15), "5000 Tb/s", "no unit past the last");
    }

    function test_formatUnknown() {
        compare(TrafficModel.format(-1), "– b/s");
        compare(TrafficModel.format(undefined), "– b/s");
        compare(TrafficModel.format(NaN), "– b/s");
    }

    name: "TrafficModel"
}
