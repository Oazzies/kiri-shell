.pragma library

// AudioModel: the volume arithmetic of services/Audio.qml, kept apart from Quickshell so
// qmltestrunner can test it. Volumes are PipeWire's: 0 is silent, 1 is 100 %, the scale wpctl
// shows. Greige never sets more than 1 (no over-amplification); something else may, and the
// shell then shows the real value.

/** Returns `volume` limited to what Greige sets: 0 to 1, in whole percent. */
function clamp(volume) {
    if (!(volume > 0))
        return 0;
    return Math.min(100, Math.round(volume * 100)) / 100;
}

/** Returns the volume one step of `delta` (such as 0.05 or -0.05) away from `volume`. */
function stepped(volume, delta) {
    return clamp(Math.min(volume, 1) + delta);
}

/** Returns `volume` in whole percent, as shown ("64"). */
function percent(volume) {
    return Math.round(Math.max(0, volume) * 100);
}

/**
 * Returns true when two readings of the output, { id, volume, muted } or null while there's
 * none, are a change of volume or mute on the same device: the change the volume pill shows.
 * A different device, or a device appearing, isn't one.
 */
function isLevelChange(before, after) {
    if (before === null || after === null || before.id !== after.id)
        return false;
    return before.volume !== after.volume || before.muted !== after.muted;
}
