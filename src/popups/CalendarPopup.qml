pragma ComponentBehavior: Bound

import QtQuick
import "CalendarModel.js" as CalendarModel
import qs.components
import qs.notifications
import qs.services
import qs.theme

// CalendarPopup: what the bar's clock opens, as design/Popups.dc.html draws it: the calendar
// card (the time, the date line, a month you can page through, today in red) and, to its
// left, the notification history. The calendar stays under the clock; the history hides
// while it's empty. It opens on the current month each time, because it's created fresh.
PopupSurface {
    id: root

    // The month shown.
    property int year: Time.now.getFullYear()
    property int month: Time.now.getMonth()
    // Today as a number (year, month, day): it changes once a day, so the grid isn't rebuilt
    // every minute.
    readonly property int todayKey: Time.now.getFullYear() * 10000 + Time.now.getMonth() * 100 + Time.now.getDate()
    readonly property var cells: CalendarModel.monthGrid(root.year, root.month, new Date(Math.floor(root.todayKey / 10000), Math.floor(root.todayKey / 100) % 100, root.todayKey % 100))

    // Pages the calendar by `step` months.
    function page(step: int): void {
        const next = CalendarModel.addMonths(root.year, root.month, step);
        root.year = next.year;
        root.month = next.month;
    }

    name: "calendar"
    anchorPoint: card.x + card.width / 2
    Component.onCompleted: {
        // Fixed from here on, so the month shown doesn't jump at midnight.
        root.year = Time.now.getFullYear();
        root.month = Time.now.getMonth();
    }

    Row {
        spacing: Tokens.calendarColumnGap

        NotificationHistory {
            maxHeight: root.height - Tokens.popupOffset - Tokens.popupEdgeMargin
            onActivated: Popups.close()
        }

        Rectangle {
            id: card

            width: Tokens.calendarWidth
            height: content.implicitHeight + 2 * Tokens.calendarPadding
            color: Tokens.popup
            border.width: Tokens.borderWidth
            border.color: Tokens.border
            radius: Tokens.radiusPopup
            // Holds the popup's focus, so PageUp and PageDown reach it; Escape goes on to the
            // surface.
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
                    root.page(event.key === Qt.Key_PageUp ? -1 : 1);
                    event.accepted = true;
                }
            }

            Column {
                id: content

                x: Tokens.calendarPadding
                y: Tokens.calendarPadding
                width: card.width - 2 * Tokens.calendarPadding

                Text {
                    text: Time.desktopTime
                    color: Tokens.clockBlack
                    font.family: Tokens.fontDisplay
                    font.pixelSize: Tokens.fontSizeCalendarClock
                    font.weight: Tokens.fontWeightDisplay
                    font.letterSpacing: Tokens.trackingDisplay * Tokens.fontSizeCalendarClock
                    lineHeightMode: Text.FixedHeight
                    lineHeight: Tokens.fontSizeCalendarClock
                }

                Text {
                    topPadding: Tokens.calendarDateTop
                    bottomPadding: Tokens.calendarDateBottom
                    text: Time.dateLine
                    color: Tokens.text
                    font.family: Tokens.fontDisplay
                    font.pixelSize: Tokens.fontSizeCaption
                    font.weight: Tokens.fontWeightHeading
                    font.letterSpacing: Tokens.trackingCalendarDate * Tokens.fontSizeCaption
                    font.capitalization: Font.AllUppercase
                }

                Item {
                    width: content.width
                    height: Tokens.calendarNavSize + Tokens.calendarMonthBottom

                    Text {
                        anchors.left: parent.left
                        y: (Tokens.calendarNavSize - height) / 2
                        text: CalendarModel.monthTitle(root.year, root.month, Time.dateLocale)
                        color: Tokens.text
                        font.family: Tokens.fontUi
                        font.pixelSize: Tokens.fontSizeTitle
                        font.weight: Tokens.fontWeightTitle
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: Tokens.calendarNavGap

                        IconButton {
                            implicitWidth: Tokens.calendarNavSize
                            implicitHeight: Tokens.calendarNavSize
                            plain: true
                            icon: "chevronLeft"
                            iconSize: Tokens.calendarNavIconSize
                            label: qsTr("Previous month")
                            onClicked: root.page(-1)
                        }

                        IconButton {
                            implicitWidth: Tokens.calendarNavSize
                            implicitHeight: Tokens.calendarNavSize
                            plain: true
                            icon: "chevronRight"
                            iconSize: Tokens.calendarNavIconSize
                            label: qsTr("Next month")
                            onClicked: root.page(1)
                        }
                    }
                }

                Grid {
                    id: grid

                    columns: 7
                    rowSpacing: Tokens.calendarRowGap

                    Repeater {
                        model: CalendarModel.weekdayHeads(Time.dateLocale)

                        delegate: Text {
                            required property string modelData

                            width: content.width / 7
                            height: Tokens.calendarHeadHeight
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            color: Tokens.inkSoft
                            font.family: Tokens.fontUi
                            font.pixelSize: Tokens.fontSizeCaption
                            font.weight: Tokens.fontWeightTitle
                        }
                    }

                    Repeater {
                        model: root.cells

                        delegate: Item {
                            id: cell

                            required property var modelData

                            width: content.width / 7
                            height: Tokens.calendarDaySize

                            Rectangle {
                                anchors.centerIn: parent
                                width: Tokens.calendarDaySize
                                height: Tokens.calendarDaySize
                                radius: width / 2
                                color: cell.modelData.today ? Tokens.dangerFill : Tokens.hoverClear

                                Text {
                                    anchors.centerIn: parent
                                    text: cell.modelData.day
                                    color: {
                                        if (cell.modelData.today)
                                            return Tokens.onDanger;
                                        return cell.modelData.inMonth ? Tokens.text : Tokens.inkSoft;
                                    }
                                    font.family: Tokens.fontUi
                                    font.pixelSize: Tokens.fontSizeBody
                                    font.weight: cell.modelData.today ? Tokens.fontWeightTitle : Font.Normal
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
