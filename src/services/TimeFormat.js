.pragma library

// TimeFormat: the text of the desktop clock and its date line, as design/Main.dc.html draws
// them ("15.12" and "Sunday · 06 December"). The date's day and month names come from the
// locale passed in, which the shell takes from the system's date locale (the owner chose it
// over the design's English in Phase 3). Pure JS, so qmltestrunner can test it.

/** Returns the big clock's text: 24-hour time with a dot, "HH.mm". */
function desktopTime(date) {
    return Qt.formatTime(date, "HH.mm");
}

/**
 * Returns the locale name dates should use, from the environment the way POSIX resolves the
 * date category: LC_ALL, then LC_TIME, then LANG, the first that's set. The encoding and
 * modifier are dropped ("nl_NL.UTF-8" gives "nl_NL"). "C" and "POSIX" give "C", Qt's
 * name for that locale (English names). Returns "" when nothing is set, meaning Qt's
 * default. Qt.locale() alone follows LANG and ignores LC_TIME (checked with Quickshell
 * 0.3.2 on Qt 6.12), so the shell asks for this one by name.
 */
function localeName(lcAll, lcTime, lang) {
    const value = [lcAll, lcTime, lang].find(v => typeof v === "string" && v !== "") || "";
    const name = value.split(".")[0].split("@")[0];
    return name === "POSIX" ? "C" : name;
}

/**
 * Returns the date line in `locale`'s language: "weekday · day month", the day with two
 * digits, such as "Sunday · 06 December". The desktop draws it uppercase.
 */
function dateLine(date, locale) {
    return date.toLocaleDateString(locale, "dddd · dd MMMM");
}
