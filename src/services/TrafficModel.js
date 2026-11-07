.pragma library

// TrafficModel: the bar's network traffic figures, from the kernel's interface counters in
// /proc/net/dev, kept apart from Quickshell so qmltestrunner can test it.
// services/Traffic.qml reads the file and calls these.

/** The units the rate is shown in: bits per second with decimal prefixes, as the design's "b/s". */
const UNITS = ["b/s", "kb/s", "Mb/s", "Gb/s", "Tb/s"];

/**
 * Returns the byte counters in the text of /proc/net/dev: { interface: { rx, tx } }. Lines
 * that don't parse are skipped. Two header lines come first; each line after them is
 * "name: rx_bytes rx_packets … (8 receive fields) tx_bytes …" (proc_net_dev in the kernel's
 * Documentation/filesystems/proc.rst).
 */
function parse(text) {
    const counters = {};
    for (const line of text.split("\n")) {
        const colon = line.indexOf(":");
        if (colon < 0)
            continue;
        const name = line.slice(0, colon).trim();
        const fields = line.slice(colon + 1).trim().split(/\s+/).map(Number);
        if (name === "" || fields.length < 9 || isNaN(fields[0]) || isNaN(fields[8]))
            continue;
        counters[name] = {
            "rx": fields[0],
            "tx": fields[8]
        };
    }
    return counters;
}

/**
 * Returns the rate between two readings of one interface's counters ({ rx, tx }, bytes)
 * taken `seconds` apart: { down, up } in bits per second. Returns null when there's no
 * earlier reading, no time between them, or a counter went backwards (the interface was
 * reset, or a different one took its name).
 */
function rate(before, after, seconds) {
    if (!before || !after || !(seconds > 0))
        return null;
    const rx = after.rx - before.rx;
    const tx = after.tx - before.tx;
    if (rx < 0 || tx < 0)
        return null;
    return {
        "down": rx * 8 / seconds,
        "up": tx * 8 / seconds
    };
}

/**
 * Returns `bits` per second as the bar shows it: one decimal under 100 ("12.3 kb/s"), whole
 * numbers from 100 ("640 kb/s"), the unit stepping up at 1000. A negative or missing value
 * shows as "– b/s".
 */
function format(bits) {
    if (typeof bits !== "number" || !(bits >= 0))
        return "– " + UNITS[0];
    let value = bits;
    let unit = 0;
    // 999.5 would round to "1000"; it shows as "1.0" of the next unit instead.
    while (value >= 999.5 && unit < UNITS.length - 1) {
        value /= 1000;
        unit++;
    }
    return (value < 99.95 ? value.toFixed(1) : String(Math.round(value))) + " " + UNITS[unit];
}
