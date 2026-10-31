.pragma library

// CalendarModel: the calendar popup's month grid, kept apart from the UI so qmltestrunner can
// test it. Weeks start on Monday, as in design/Popups.dc.html. Day and month names come from
// the locale passed in, the system's date locale (services/Time.qml).

/**
 * Returns the days to draw for `month` (0–11) of `year`: whole weeks from Monday to Sunday,
 * starting with the week of the 1st and ending with the week of the last day, so 4 to 6
 * rows. Each cell is { day, inMonth, today }: `inMonth` is false for the muted days of the
 * months either side, and `today` is true for the cell matching Date `today`.
 */
function monthGrid(year, month, today) {
    const first = new Date(year, month, 1);
    // getDay() counts from Sunday; Monday-first puts Monday at 0.
    const lead = (first.getDay() + 6) % 7;
    const days = new Date(year, month + 1, 0).getDate();
    const total = Math.ceil((lead + days) / 7) * 7;
    const cells = [];
    for (let i = 0; i < total; i++) {
        const date = new Date(year, month, 1 - lead + i);
        cells.push({
            "day": date.getDate(),
            "inMonth": date.getMonth() === ((month % 12) + 12) % 12,
            "today": date.getFullYear() === today.getFullYear() && date.getMonth() === today.getMonth() && date.getDate() === today.getDate()
        });
    }
    return cells;
}

/**
 * Returns the weekday headings, Monday first: the locale's short day names cut to two
 * letters, first letter capitalised ("Mo", "Tu"; "Ma", "Di" in Dutch), as the design draws.
 */
function weekdayHeads(locale) {
    const heads = [];
    // Qt numbers days 1 (Monday) to 7 (Sunday).
    for (let day = 1; day <= 7; day++)
        heads.push(capitalise(locale.dayName(day, 1).slice(0, 2)));
    return heads;
}

/** Returns the month heading, such as "December 2026" ("December 2026" in Dutch, too). */
function monthTitle(year, month, locale) {
    return capitalise(locale.standaloneMonthName(month, 0)) + " " + year;
}

/** Returns `year` and `month` moved by `step` months, as { year, month }. */
function addMonths(year, month, step) {
    const date = new Date(year, month + step, 1);
    return {
        "year": date.getFullYear(),
        "month": date.getMonth()
    };
}

function capitalise(s) {
    return s.charAt(0).toUpperCase() + s.slice(1);
}
