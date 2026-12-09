.pragma library

// SettingsModel: the choices the Settings window offers for numbers and times, and how it
// labels them, kept apart from Quickshell so qmltestrunner can test it. Every choice is
// inside the range config/ConfigSchema.js accepts. A value the user wrote into the config
// file that isn't a choice is kept and offered too, so opening Settings never changes it.

/** Seconds before dimming, locking or suspending; 0 is never. */
const IDLE_CHOICES = [0, 60, 120, 300, 600, 900, 1800, 3600];
/** How many clipboard entries are kept. */
const CLIPBOARD_CHOICES = [25, 50, 100, 250, 500, 750];
/** Hours between update checks. */
const UPDATE_CHOICES = [1, 2, 3, 6, 12, 24];
/** The night light's warmth in kelvin, warmest first. */
const TEMPERATURE_CHOICES = [3000, 3500, 4000, 4500, 5000];
/** The bar's metrics, in the bar's order. */
const METRICS = ["cpu", "ram", "gpu", "disk"];

const SECONDS_PER_MINUTE = 60;
const MINUTES_PER_HOUR = 60;
const HOURS_PER_DAY = 24;

/**
 * Returns `choices` with `current` added in order if it isn't one of them, so a value
 * written by hand shows as chosen. Numbers sort by value, "HH:MM" times as text.
 */
function withCurrent(choices, current) {
    if (choices.indexOf(current) >= 0)
        return choices.slice();
    return choices.concat([current]).sort((a, b) => a < b ? -1 : a > b ? 1 : 0);
}

/** Returns a number of seconds as the Settings window shows it: "Never", "5 min", "1 h". */
function durationLabel(seconds) {
    if (seconds <= 0)
        return "Never";
    if (seconds < SECONDS_PER_MINUTE)
        return seconds + " s";
    const minutes = Math.round(seconds / SECONDS_PER_MINUTE);
    if (minutes < MINUTES_PER_HOUR)
        return minutes + " min";
    const hours = Math.floor(minutes / MINUTES_PER_HOUR);
    const rest = minutes % MINUTES_PER_HOUR;
    return rest === 0 ? hours + " h" : hours + " h " + rest + " min";
}

/** Returns a number of hours as "Every hour" or "Every 6 hours". */
function intervalLabel(hours) {
    return hours === 1 ? "Every hour" : "Every " + hours + " hours";
}

/** Returns the day's whole hours as "HH:00", from "00:00" to "23:00". */
function hours() {
    const list = [];
    for (let h = 0; h < HOURS_PER_DAY; h++)
        list.push((h < 10 ? "0" : "") + h + ":00");
    return list;
}

/**
 * Returns the metrics list with `name` shown (`on`) or hidden, in the bar's order, keeping
 * only known names.
 */
function toggleMetric(metrics, name, on) {
    return METRICS.filter(m => m === name ? on : metrics.indexOf(m) >= 0);
}

/** Returns true if two lists hold the same entries in the same order. */
function sameList(a, b) {
    return a.length === b.length && a.every((value, i) => value === b[i]);
}
