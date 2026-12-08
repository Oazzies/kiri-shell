pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "SystemStatsModel.js" as Model
import qs.theme

// SystemStats: the system metrics the bar shows next to the network traffic (Phase 11a): CPU
// and GPU load, memory in use and the root file system's space in use, each in percent.
// None of them has an event, so they're read on timers (the kind the rules allow), only the
// ones the config asks for (bar.metrics), and only while the bar is on screen, so a
// fullscreen game stops every reading:
// - CPU and memory: /proc/stat and /proc/meminfo, every Tokens.statsInterval.
// - GPU: amdgpu's gpu_busy_percent file on the same timer, or else one long-running
//   nvidia-smi that prints on that interval itself (starting it each time would cost more
//   than the reading); stopped, not left running, when the bar goes. Neither there (such as
//   an Intel GPU): the metric hides.
// - Storage: df, every Tokens.statsDiskInterval; space changes slowly.
// Reading is asynchronous. A source that fails hides its metric with one warning, and is
// tried again every Tokens.statsRetryInterval. The parsing is in SystemStatsModel.js.
Singleton {
    id: root

    /// The metrics the config asks for, in the bar's order: of "cpu", "ram", "gpu", "disk".
    readonly property list<string> metrics: Model.shown(Config.barMetrics)
    /// True while the bar is on screen (the main screen, not under a fullscreen window).
    readonly property bool watching: Screens.main !== null && !Windows.hasFullscreen(Screens.main)

    /// Whether the bar shows the CPU load: asked for, and /proc/stat reads.
    readonly property bool cpuAvailable: root.metrics.includes("cpu") && !root.cpuFailed
    /// The CPU load in percent, or -1 while unknown (the first reading, after a pause).
    readonly property real cpu: root.cpuPercent
    /// Whether the bar shows the memory in use: asked for, and /proc/meminfo reads.
    readonly property bool ramAvailable: root.metrics.includes("ram") && !root.ramFailed
    /// Memory in use in bytes (not available to new apps without swapping), or -1.
    readonly property real ramUsed: root.ramUsedBytes
    /// All memory in bytes, or -1.
    readonly property real ramTotal: root.ramTotalBytes
    /// Whether the bar shows the GPU load: asked for, a source found, and it reads.
    readonly property bool gpuAvailable: root.metrics.includes("gpu") && root.gpuSource !== "none" && !root.gpuFailed
    /// The first GPU's load in percent, or -1 while unknown.
    readonly property real gpu: root.gpuPercent
    /// Whether the bar shows the storage in use: asked for, and df answers.
    readonly property bool diskAvailable: root.metrics.includes("disk") && !root.diskFailed
    /// Space in use on the root file system in bytes, or -1.
    readonly property real diskUsed: root.diskUsedBytes
    /// The root file system's size in bytes, or -1.
    readonly property real diskTotal: root.diskTotalBytes

    /// The CPU load as the bar shows it, such as "12%", or "–%".
    readonly property string cpuText: Model.percentText(root.cpu)
    /// The memory in use as the bar shows it, in percent.
    readonly property string ramText: Model.percentText(Model.share(root.ramUsed, root.ramTotal))
    /// The GPU load as the bar shows it.
    readonly property string gpuText: Model.percentText(root.gpu)
    /// The storage in use as the bar shows it, in percent.
    readonly property string diskText: Model.percentText(Model.share(root.diskUsed, root.diskTotal))
    /// One line naming every metric shown, with sizes, for the bar's tooltip.
    readonly property string summary: [root.cpuAvailable ? qsTr("CPU %1").arg(root.cpuText) : "", root.ramAvailable ? qsTr("RAM %1 of %2").arg(Model.gigabytes(root.ramUsed)).arg(Model.gigabytes(root.ramTotal)) : "", root.gpuAvailable ? qsTr("GPU %1").arg(root.gpuText) : "", root.diskAvailable ? qsTr("Storage %1 of %2 used").arg(Model.gigabytes(root.diskUsed)).arg(Model.gigabytes(root.diskTotal)) : ""].filter(part => part !== "").join(" · ")

    // QML has no private properties; only this file writes these.
    /// Internal: reading each metric now (asked for and the bar on screen).
    readonly property bool cpuWatching: root.watching && root.metrics.includes("cpu")
    /// Internal: see cpuWatching.
    readonly property bool ramWatching: root.watching && root.metrics.includes("ram")
    /// Internal: see cpuWatching.
    readonly property bool gpuWatching: root.watching && root.metrics.includes("gpu")
    /// Internal: see cpuWatching.
    readonly property bool diskWatching: root.watching && root.metrics.includes("disk")
    /// Internal: the latest CPU load, -1 while unknown.
    property real cpuPercent: -1
    /// Internal: the previous /proc/stat reading, { busy, total }, or null. A var: a plain
    /// object.
    property var cpuLast: null
    /// Internal: /proc/stat couldn't be read.
    property bool cpuFailed: false
    /// Internal: the latest memory figures, -1 while unknown.
    property real ramUsedBytes: -1
    /// Internal: see ramUsedBytes.
    property real ramTotalBytes: -1
    /// Internal: /proc/meminfo couldn't be read.
    property bool ramFailed: false
    /// Internal: where the GPU load comes from: "" until looked for, a gpu_busy_percent
    /// path, "nvidia" for nvidia-smi, or "none".
    property string gpuSource: ""
    /// Internal: the latest GPU load, -1 while unknown.
    property real gpuPercent: -1
    /// Internal: the GPU's source failed; tried again after a while.
    property bool gpuFailed: false
    /// Internal: the latest storage figures, -1 while unknown.
    property real diskUsedBytes: -1
    /// Internal: see diskUsedBytes.
    property real diskTotalBytes: -1
    /// Internal: df failed; tried again on its next turn.
    property bool diskFailed: false
    /// Internal: nvidia-smi should run: the GPU's load wanted from it, and it hasn't failed.
    readonly property bool nvidiaWanted: root.gpuWatching && !root.gpuFailed && root.gpuSource === "nvidia"
    /// Internal: nvidia-smi was asked to stop and hasn't exited yet.
    property bool nvidiaStopping: false
    /// Internal: the metrics whose failure was already logged, so each is said once until it
    /// recovers. A var: a plain object, { metric: true }.
    property var warned: ({})

    // Readings taken before a pause would average over the pause.
    onCpuWatchingChanged: {
        root.cpuLast = null;
        root.cpuPercent = -1;
    }
    onGpuWatchingChanged: root.gpuPercent = -1
    onNvidiaWantedChanged: root.syncNvidia()

    // Logs `reason` for `metric` once, until it reads again.
    function fail(metric: string, reason: string): void {
        if (root.warned[metric] !== true)
            console.warn(Log.stats, reason + "; the " + metric + " metric is hidden");
        root.warned[metric] = true;
    }

    // Notes a good reading of `metric`, after a failure that was logged.
    function recovered(metric: string): void {
        if (root.warned[metric] !== true)
            return;
        root.warned[metric] = false;
        console.info(Log.stats, "the " + metric + " metric reads again");
    }

    FileView {
        id: cpuFile

        // Set only while watching: setting it takes the first reading, clearing it lets go.
        path: root.cpuWatching ? "/proc/stat" : ""
        blockLoading: false
        // Errors are reported through our own category instead of Quickshell's.
        printErrors: false
        onLoaded: {
            const now = Model.parseCpu(cpuFile.text());
            if (!now) {
                root.cpuFailed = true;
                root.fail("cpu", "/proc/stat has no cpu line");
                return;
            }
            root.cpuFailed = false;
            root.recovered("cpu");
            root.cpuPercent = Model.cpuPercent(root.cpuLast, now);
            root.cpuLast = now;
        }
        onLoadFailed: error => {
            root.cpuFailed = true;
            root.fail("cpu", "cannot read /proc/stat (" + FileViewError.toString(error) + ")");
        }
    }

    FileView {
        id: ramFile

        path: root.ramWatching ? "/proc/meminfo" : ""
        blockLoading: false
        printErrors: false
        onLoaded: {
            const memory = Model.parseMemory(ramFile.text());
            if (!memory) {
                root.ramFailed = true;
                root.fail("ram", "/proc/meminfo has no MemTotal or MemAvailable");
                return;
            }
            root.ramFailed = false;
            root.recovered("ram");
            root.ramUsedBytes = memory.used;
            root.ramTotalBytes = memory.total;
        }
        onLoadFailed: error => {
            root.ramFailed = true;
            root.fail("ram", "cannot read /proc/meminfo (" + FileViewError.toString(error) + ")");
        }
    }

    // Looks for the GPU's load once, the first time it's asked for: amdgpu's file, else
    // nvidia-smi. Through sh for the glob.
    Process {
        id: gpuFind

        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && { echo \"$f\"; exit 0; }; done; command -v nvidia-smi >/dev/null && { echo nvidia; exit 0; }; exit 1"]
        running: root.gpuWatching && root.gpuSource === ""
        stdout: StdioCollector {
            id: gpuFindOut
        }
        stderr: StdioCollector {
            id: gpuFindErr
        }
        onExited: code => {
            // Stopped because the metric stopped being watched (a fullscreen window, the
            // config): looked for again next time.
            if (code !== 0 && !root.gpuWatching)
                return;
            if (code === 0 && gpuFindOut.text.trim() !== "") {
                root.gpuSource = gpuFindOut.text.trim();
                console.info(Log.stats, "the GPU load comes from " + (root.gpuSource === "nvidia" ? "nvidia-smi" : root.gpuSource));
                return;
            }
            if (code !== 1)
                console.warn(Log.stats, "looking for the GPU load failed (exit " + code + "): " + gpuFindErr.text.trim());
            else
                console.info(Log.stats, "no GPU load to show (no amdgpu gpu_busy_percent, no nvidia-smi); the GPU metric is hidden");
            root.gpuSource = "none";
        }
    }

    FileView {
        id: gpuFile

        path: root.gpuWatching && !root.gpuFailed && root.gpuSource.startsWith("/") ? root.gpuSource : ""
        blockLoading: false
        printErrors: false
        onLoaded: root.gpuRead(gpuFile.text())
        onLoadFailed: error => root.gpuFail("cannot read " + root.gpuSource + " (" + FileViewError.toString(error) + ")")
    }

    Process {
        id: nvidia

        command: ["nvidia-smi", "-i", "0", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits", "-lms", String(Tokens.statsInterval)]
        stdout: SplitParser {
            onRead: data => root.gpuRead(data)
        }
        stderr: StdioCollector {
            id: nvidiaErr
        }
        // It runs until stopped; exiting on its own (the driver went away) is a failure. The
        // exit of a stop it was asked for can come after it's wanted again (a fullscreen
        // window gone in a moment), so it starts again only once the old one has exited.
        onExited: code => {
            if (root.nvidiaStopping) {
                root.nvidiaStopping = false;
                root.syncNvidia();
                return;
            }
            root.gpuFail("nvidia-smi stopped (exit " + code + "): " + nvidiaErr.text.trim());
        }
    }

    // Starts or stops nvidia-smi as nvidiaWanted says; a stop under way finishes first.
    function syncNvidia(): void {
        if (root.nvidiaStopping)
            return;
        if (root.nvidiaWanted && !nvidia.running) {
            nvidia.running = true;
        } else if (!root.nvidiaWanted && nvidia.running) {
            root.nvidiaStopping = true;
            nvidia.running = false;
        }
    }

    // Takes one reading of the GPU's load from either source.
    function gpuRead(text: string): void {
        const percent = Model.parseGpu(text);
        if (percent < 0) {
            root.gpuFail("the GPU load doesn't read as a percentage");
            return;
        }
        root.recovered("gpu");
        root.gpuPercent = percent;
    }

    // Hides the GPU's load for `reason` until the retry.
    function gpuFail(reason: string): void {
        root.gpuFailed = true;
        root.gpuPercent = -1;
        root.fail("gpu", reason);
    }

    Process {
        id: df

        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            id: dfOut
        }
        stderr: StdioCollector {
            id: dfErr
        }
        onExited: code => {
            const space = code === 0 ? Model.parseDisk(dfOut.text) : null;
            if (!space) {
                root.diskFailed = true;
                root.fail("disk", code === 0 ? "df's output doesn't parse" : "df failed (exit " + code + "): " + dfErr.text.trim());
                return;
            }
            root.diskFailed = false;
            root.recovered("disk");
            root.diskUsedBytes = space.used;
            root.diskTotalBytes = space.total;
        }
    }

    Timer {
        interval: Tokens.statsInterval
        repeat: true
        running: (root.cpuWatching && !root.cpuFailed) || (root.ramWatching && !root.ramFailed) || gpuFile.path !== ""
        onTriggered: {
            if (root.cpuWatching && !root.cpuFailed)
                cpuFile.reload();
            if (root.ramWatching && !root.ramFailed)
                ramFile.reload();
            if (gpuFile.path !== "")
                gpuFile.reload();
        }
    }

    Timer {
        interval: Tokens.statsDiskInterval
        repeat: true
        triggeredOnStart: true
        running: root.diskWatching
        onTriggered: df.running = true
    }

    // A failed CPU, memory or GPU source that's still shown is tried again after a while
    // (df tries on its own turn): a driver reloaded, nvidia-smi back. A machine where no GPU
    // source was found isn't searched again until the shell restarts.
    Timer {
        interval: Tokens.statsRetryInterval
        repeat: true
        running: (root.cpuWatching && root.cpuFailed) || (root.ramWatching && root.ramFailed) || (root.gpuWatching && root.gpuFailed)
        onTriggered: {
            if (root.gpuWatching)
                root.gpuFailed = false;
            if (root.cpuWatching && root.cpuFailed)
                cpuFile.reload();
            if (root.ramWatching && root.ramFailed)
                ramFile.reload();
        }
    }
}
