.pragma library

// ShareModel: the screen-share picker's rules, kept as plain JS so qmltestrunner can test
// them. xdg-desktop-portal-wlr hands its chooser the outputs one per line; the chooser
// (portals/greige-share-picker) passes them on, with the path of a pipe for the answer.

/** Returns the output names in `text` (one per line), trimmed, without blanks or repeats. */
function names(text) {
    const seen = [];
    for (const line of (text ?? "").split(/\r?\n/)) {
        const name = line.trim();
        if (name !== "" && seen.indexOf(name) < 0)
            seen.push(name);
    }
    return seen;
}

/**
 * Returns true if `path` names a file directly inside `runtimeDir`/kiri-shell: the only place the
 * shell will write an answer to. `runtimeDir` is $XDG_RUNTIME_DIR, which only the user can
 * reach.
 */
function replyAllowed(path, runtimeDir) {
    if (!runtimeDir || !runtimeDir.startsWith("/") || !path)
        return false;
    const folder = runtimeDir.replace(/\/+$/, "") + "/kiri-shell/";
    if (!path.startsWith(folder))
        return false;
    return /^[A-Za-z0-9._-]+$/.test(path.slice(folder.length)) && !/^\.+$/.test(path.slice(folder.length));
}

/** Returns the names of `offered` the shell has a screen for, keeping xdg's order. */
function present(offered, screenNames) {
    return offered.filter(name => screenNames.indexOf(name) >= 0);
}

/**
 * Returns the screen whose card takes the keyboard: the focused window's screen if it's
 * offered, else the first offered one, else "".
 */
function keyScreen(offered, activeName) {
    if (offered.indexOf(activeName) >= 0)
        return activeName;
    return offered.length > 0 ? offered[0] : "";
}

/** Returns a screen's size in device pixels, such as "2560 × 1440". */
function sizeLabel(width, height, ratio) {
    const r = ratio > 0 ? ratio : 1;
    return Math.round(width * r) + " × " + Math.round(height * r);
}
