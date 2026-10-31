// Unit tests for src/popups/CalendarModel.js: the month grid, weekday headings and titles.
import QtQuick
import QtTest
import "../../src/popups/CalendarModel.js" as CalendarModel

TestCase {
    // Sunday 6 December 2026, the day the design draws.
    readonly property date today: new Date(2026, 11, 6, 15, 12)

    function test_decemberAsDrawn() {
        // The design: 30 November muted, 1–31 December, 1–3 January muted; 35 cells.
        const cells = CalendarModel.monthGrid(2026, 11, today);
        compare(cells.length, 35);
        compare(cells[0].day, 30);
        verify(!cells[0].inMonth);
        compare(cells[1].day, 1);
        verify(cells[1].inMonth);
        compare(cells[31].day, 31);
        compare(cells.slice(32).map(c => c.day), [1, 2, 3]);
        verify(cells.slice(32).every(c => !c.inMonth));
    }

    function test_todayMarkedOnce() {
        const cells = CalendarModel.monthGrid(2026, 11, today);
        const marked = cells.filter(c => c.today);
        compare(marked.length, 1);
        compare(marked[0].day, 6);
        compare(CalendarModel.monthGrid(2027, 0, today).filter(c => c.today).length, 0, "another month");
    }

    function test_monthStartingOnMonday() {
        // 1 February 2027 is a Monday: no leading days, 28 days fill exactly four weeks.
        const cells = CalendarModel.monthGrid(2027, 1, today);
        compare(cells.length, 28);
        compare(cells[0].day, 1);
        verify(cells.every(c => c.inMonth));
    }

    function test_sixRows() {
        // 1 August 2027 is a Sunday: six leading days, six rows.
        const cells = CalendarModel.monthGrid(2027, 7, today);
        compare(cells.length, 42);
        compare(cells[6].day, 1);
    }

    function test_weekdayHeads() {
        compare(CalendarModel.weekdayHeads(Qt.locale("en_US")), ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]);
        compare(CalendarModel.weekdayHeads(Qt.locale("nl_NL")), ["Ma", "Di", "Wo", "Do", "Vr", "Za", "Zo"]);
    }

    function test_monthTitle() {
        compare(CalendarModel.monthTitle(2026, 11, Qt.locale("en_US")), "December 2026");
        compare(CalendarModel.monthTitle(2026, 11, Qt.locale("nl_NL")), "December 2026");
        compare(CalendarModel.monthTitle(2027, 2, Qt.locale("nl_NL")), "Maart 2027");
    }

    function test_addMonthsAcrossYears() {
        compare(CalendarModel.addMonths(2026, 11, 1), {
            "year": 2027,
            "month": 0
        });
        compare(CalendarModel.addMonths(2026, 0, -1), {
            "year": 2025,
            "month": 11
        });
    }

    name: "CalendarModel"
}
