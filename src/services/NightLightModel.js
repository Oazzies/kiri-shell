.pragma library

// NightLightModel: the night light's schedule arithmetic, for services/NightLight.qml, kept
// apart from Quickshell so qmltestrunner can test it. Times are "HH:MM", 24-hour, already
// checked by the config schema.

/** Returns "HH:MM" as minutes after midnight. */
function minutes(time) {
    const parts = time.split(":");
    return parseInt(parts[0], 10) * 60 + parseInt(parts[1], 10);
}

/**
 * Returns true if `now` (minutes after midnight) falls in the warm part of a schedule that
 * turns warm at `from` and back at `to`. It may cross midnight (20:00 to 07:00) or not
 * (13:00 to 15:00).
 */
function isNight(now, from, to) {
    const start = minutes(from);
    const end = minutes(to);
    if (start < end)
        return now >= start && now < end;
    return now >= start || now < end;
}

/**
 * Returns what the night light tile says under its title: when it's on during the warm
 * part, until when; otherwise from when, as the design draws the tile while off.
 */
function subtitle(on, night, from, to) {
    return on && night ? "Until " + to : "From " + from;
}

/** Returns wlsunset's arguments for the schedule: warm at `from`, daylight at `to`. */
function wlsunsetArgs(from, to, temperature) {
    return ["-s", from, "-S", to, "-t", String(temperature)];
}
