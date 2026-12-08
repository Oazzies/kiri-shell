// Unit tests for src/services/SystemStatsModel.js: reading /proc/stat, /proc/meminfo, the GPU
// tools and df, and the bar's figures.
import QtQuick
import QtTest
import "../../src/services/SystemStatsModel.js" as Model

TestCase {
    function test_parseCpu() {
        // user nice system idle iowait irq softirq steal guest guest_nice
        const stat = "cpu  100 20 30 800 50 0 0 0 7 0\ncpu0 50 10 15 400 25 0 0 0 7 0\nintr 1 2 3\n";
        compare(Model.parseCpu(stat), {
            "busy": 150,
            "total": 1000
        }, "idle and iowait are idle; guest isn't counted twice");
    }

    function test_parseCpuBadInput() {
        compare(Model.parseCpu(""), null);
        compare(Model.parseCpu("cpu0 1 2 3 4 5\n"), null, "only a per-CPU line");
        compare(Model.parseCpu("cpu  1 2 x 4 5\n"), null, "not a number");
        compare(Model.parseCpu("cpu  1 2 3\n"), null, "too few fields");
    }

    function test_cpuPercent() {
        compare(Model.cpuPercent({
            "busy": 100,
            "total": 1000
        }, {
            "busy": 125,
            "total": 1100
        }), 25);
        compare(Model.cpuPercent(null, {
            "busy": 1,
            "total": 2
        }), -1, "no earlier reading");
        compare(Model.cpuPercent({
            "busy": 1,
            "total": 2
        }, {
            "busy": 1,
            "total": 2
        }), -1, "no time between them");
        compare(Model.cpuPercent({
            "busy": 500,
            "total": 900
        }, {
            "busy": 100,
            "total": 1000
        }), -1, "a counter went backwards");
    }

    function test_parseMemory() {
        const meminfo = "MemTotal:       32777052 kB\nMemFree:         1000000 kB\nMemAvailable:   18608172 kB\nBuffers:            1000 kB\n";
        compare(Model.parseMemory(meminfo), {
            "used": (32777052 - 18608172) * 1024,
            "total": 32777052 * 1024
        });
        compare(Model.parseMemory("MemTotal: 100 kB\n"), null, "no MemAvailable");
        compare(Model.parseMemory(""), null);
        compare(Model.parseMemory("MemTotal: 100 kB\nMemAvailable: 200 kB\n"), null, "more available than there is");
    }

    function test_parseGpu() {
        compare(Model.parseGpu("37"), 37, "nvidia-smi");
        compare(Model.parseGpu("5\n"), 5, "gpu_busy_percent");
        compare(Model.parseGpu("[N/A]"), -1);
        compare(Model.parseGpu(""), -1);
        compare(Model.parseGpu("140"), -1, "out of range");
    }

    function test_parseDisk() {
        compare(Model.parseDisk("        Used         1B-blocks\n412000000000 931000000000\n"), {
            "used": 412000000000,
            "total": 931000000000
        });
        compare(Model.parseDisk("Used 1B-blocks\n"), null, "header only");
        compare(Model.parseDisk("Used 1B-blocks\nx 5\n"), null, "not a number");
        compare(Model.parseDisk("Used 1B-blocks\n9 5\n"), null, "more used than there is");
    }

    function test_share() {
        compare(Model.share(1, 4), 25);
        compare(Model.share(1, 0), -1);
        compare(Model.share(-1, 4), -1);
    }

    function test_percentText() {
        compare(Model.percentText(37.4), "37%");
        compare(Model.percentText(99.6), "100%");
        compare(Model.percentText(0), "0%");
        compare(Model.percentText(-1), "–%");
        compare(Model.percentText(undefined), "–%");
    }

    function test_gigabytes() {
        compare(Model.gigabytes(12.44e9), "12.4 GB");
        compare(Model.gigabytes(931e9), "931 GB");
        compare(Model.gigabytes(99.96e9), "100 GB");
        compare(Model.gigabytes(-1), "–");
    }

    function test_shown() {
        compare(Model.shown(["gpu", "cpu", "cpu", "fan"]), ["cpu", "gpu"], "bar order, no repeats or unknowns");
        compare(Model.shown([]), []);
        compare(Model.shown(null), []);
        compare(Model.shown({
            "length": 2,
            "0": "ram",
            "1": "cpu"
        }), ["cpu", "ram"], "a list that isn't an Array, as a QML list<string>");
    }
}
