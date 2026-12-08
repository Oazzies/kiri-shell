.pragma library

// SystemStatsModel: the bar's system metrics (CPU, RAM, GPU, storage), from the kernel's
// /proc files and the GPU and disk tools' output, kept apart from Quickshell so
// qmltestrunner can test it. services/SystemStats.qml reads the sources and calls these.

/** The metrics there are, in the order the bar shows them. */
const METRICS = ["cpu", "ram", "gpu", "disk"];

/**
 * Returns the CPU time counters in the text of /proc/stat: { busy, total }, in clock ticks
 * since boot, from its first line, "cpu  user nice system idle iowait irq softirq steal
 * guest guest_nice" (proc_stat in the kernel's Documentation/filesystems/proc.rst). Idle
 * and iowait are idle time; guest time is already counted in user and nice. Returns null if
 * the line isn't there or doesn't parse.
 */
function parseCpu(text) {
    const line = String(text).split("\n").find(l => l.startsWith("cpu "));
    if (!line)
        return null;
    const fields = line.slice(4).trim().split(/\s+/).slice(0, 8).map(Number);
    if (fields.length < 5 || fields.some(isNaN))
        return null;
    const total = fields.reduce((sum, value) => sum + value, 0);
    return {
        "busy": total - fields[3] - fields[4],
        "total": total
    };
}

/**
 * Returns the CPU's busy share between two readings of parseCpu(), in percent (0 to 100),
 * or -1 when there's no earlier reading, no time between them, or a counter went backwards.
 */
function cpuPercent(before, after) {
    if (!before || !after)
        return -1;
    const total = after.total - before.total;
    const busy = after.busy - before.busy;
    if (!(total > 0) || busy < 0 || busy > total)
        return -1;
    return busy * 100 / total;
}

/**
 * Returns the memory in the text of /proc/meminfo: { used, total } in bytes, where used is
 * what isn't available to start new apps without swapping (MemTotal minus MemAvailable).
 * Returns null if either line is missing.
 */
function parseMemory(text) {
    const kib = {};
    for (const line of String(text).split("\n")) {
        const match = /^(MemTotal|MemAvailable):\s+(\d+)\s+kB$/.exec(line.trim());
        if (match)
            kib[match[1]] = Number(match[2]);
    }
    if (!(kib.MemTotal > 0) || kib.MemAvailable === undefined || kib.MemAvailable > kib.MemTotal)
        return null;
    return {
        "used": (kib.MemTotal - kib.MemAvailable) * 1024,
        "total": kib.MemTotal * 1024
    };
}

/**
 * Returns a GPU's busy share in percent from one line of its tool: nvidia-smi's
 * "--format=csv,noheader,nounits" utilisation ("37"), or amdgpu's gpu_busy_percent file
 * ("37\n"). Returns -1 for anything else, such as "[N/A]".
 */
function parseGpu(text) {
    const value = String(text).trim();
    if (!/^\d+(\.\d+)?$/.test(value))
        return -1;
    const percent = Number(value);
    return percent <= 100 ? percent : -1;
}

/**
 * Returns the root file system's space in the output of `df -B1 --output=used,size /`:
 * { used, total } in bytes, from the line after the header. Returns null if it doesn't parse.
 */
function parseDisk(text) {
    const lines = String(text).trim().split("\n");
    if (lines.length < 2)
        return null;
    const fields = lines[1].trim().split(/\s+/).map(Number);
    if (fields.length !== 2 || fields.some(isNaN) || !(fields[1] > 0) || fields[0] > fields[1])
        return null;
    return {
        "used": fields[0],
        "total": fields[1]
    };
}

/** Returns `part` of `whole` in percent, or -1 if `whole` isn't a positive number. */
function share(part, whole) {
    return whole > 0 && part >= 0 ? part * 100 / whole : -1;
}

/** Returns a percentage as the bar shows it, whole ("37%"), or "–%" when it's unknown (-1). */
function percentText(percent) {
    return typeof percent === "number" && percent >= 0 ? Math.round(percent) + "%" : "–%";
}

/**
 * Returns `bytes` in gigabytes (10^9, as disks are sold and as the traffic's units are
 * decimal) with one decimal under 100 ("12.4 GB") and whole from 100 ("931 GB"), or "–"
 * when it's unknown.
 */
function gigabytes(bytes) {
    if (typeof bytes !== "number" || !(bytes >= 0))
        return "–";
    const value = bytes / 1e9;
    return (value < 99.95 ? value.toFixed(1) : String(Math.round(value))) + " GB";
}

/**
 * Returns the metrics from a config list, in the bar's order, without unknown names or
 * repeats: ["gpu", "cpu", "cpu"] gives ["cpu", "gpu"]. Takes any list: a QML list<string>
 * isn't a JS Array.
 */
function shown(list) {
    const wanted = list ? Array.from(list) : [];
    return METRICS.filter(metric => wanted.includes(metric));
}
