.pragma library

// UpdatesModel: what the updates card says, from `checkupdates` output, kept apart from
// Quickshell so qmltestrunner can test it. services/Updates.qml runs the check.

/**
 * Returns the updates in `checkupdates` output, one "name old -> new" per line: a list of
 * { name, from, to }. Lines that don't fit are skipped.
 */
function parse(text) {
    const updates = [];
    for (const line of text.split("\n")) {
        const m = /^(\S+)\s+(\S+)\s+->\s+(\S+)\s*$/.exec(line.trim());
        if (m)
            updates.push({
                "name": m[1],
                "from": m[2],
                "to": m[3]
            });
    }
    return updates;
}

/**
 * Returns true if `name` is a kernel package: "linux" or "linux-<flavour>", such as
 * "linux-cachyos" or "linux-cachyos-lts", but not its headers or docs, the firmware, or the
 * API headers.
 */
function isKernel(name) {
    if (!/^linux(-[a-z0-9]+)*$/.test(name))
        return false;
    return !/-(headers|docs)$/.test(name) && !name.startsWith("linux-firmware") && name !== "linux-api-headers";
}

// What makes a package worth naming on the card, most important first, and whether
// updating it needs a restart to take effect.
const NOTABLE = [
    {
        "match": isKernel,
        "restart": true
    },
    {
        "match": name => name === "mesa",
        "restart": false
    },
    {
        "match": name => name.includes("nvidia"),
        "restart": true
    },
    {
        "match": name => name === "systemd",
        "restart": true
    },
    {
        "match": name => name === "glibc",
        "restart": true
    }
];

/**
 * Returns the names the card mentions from the updates `updates` (a list of { name }): up
 * to `limit` notable packages, most important first, else the first in alphabetical order.
 */
function highlights(updates, limit) {
    const names = updates.map(u => u.name).sort();
    const picked = [];
    for (const rule of NOTABLE)
        for (const name of names)
            if (rule.match(name) && !picked.includes(name))
                picked.push(name);
    for (const name of names)
        if (!picked.includes(name))
            picked.push(name);
    return picked.slice(0, limit);
}

/** Returns true if any of `updates` needs a restart to take effect (a kernel, a driver, the C library, systemd). */
function needsRestart(updates) {
    return updates.some(u => NOTABLE.some(rule => rule.restart && rule.match(u.name)));
}
