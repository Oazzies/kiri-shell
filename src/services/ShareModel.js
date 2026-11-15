.pragma library

// ShareModel: the screen-share picker's rules, kept as plain JS so qmltestrunner can test
// them. xdg-desktop-portal-wlr hands its chooser the outputs one per line; the chooser
// (portals/kiri-share-picker) passes them on, with the path of a pipe for the answer.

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
 * Returns the folder the picker script makes its pipes in: `override` ($KIRI_RUNTIME_DIR, set
 * by development and test sessions so they never touch the real session's pipes) if it's an
 * absolute path, else `runtimeDir`/kiri-shell ($XDG_RUNTIME_DIR, which only the user can
 * reach), else "" when neither is usable. portals/kiri-share-picker picks it the same way.
 */
function shareFolder(override, runtimeDir) {
    if (override && override.startsWith("/"))
        return override.replace(/\/+$/, "");
    if (runtimeDir && runtimeDir.startsWith("/"))
        return runtimeDir.replace(/\/+$/, "") + "/kiri-shell";
    return "";
}

/**
 * Returns true if `path` names a file directly inside `folder` (from shareFolder): the only
 * place the shell will write an answer to.
 */
function replyAllowed(path, folder) {
    if (!folder || !folder.startsWith("/") || !path)
        return false;
    const prefix = folder.replace(/\/+$/, "") + "/";
    if (!path.startsWith(prefix))
        return false;
    return /^[A-Za-z0-9._-]+$/.test(path.slice(prefix.length)) && !/^\.+$/.test(path.slice(prefix.length));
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

/** The writer's exit code when `timeout` ended it: nobody read the pipe. */
const exitTimedOut = 124;
/** The writer's exit code when the answer path wasn't a pipe. */
const exitNotPipe = 3;

/**
 * Returns why writing an answer failed, from the writer's exit code and the first line of its
 * error output.
 */
function writeFailure(code, firstErrorLine) {
    if (code === exitTimedOut)
        return "the picker script stopped waiting";
    if (code === exitNotPipe)
        return "the answer path isn't a pipe";
    return firstErrorLine || "exit " + code;
}

/** Returns a screen's size in device pixels, such as "2560 × 1440". */
function sizeLabel(width, height, ratio) {
    const r = ratio > 0 ? ratio : 1;
    return Math.round(width * r) + " × " + Math.round(height * r);
}
