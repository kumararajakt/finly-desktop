import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: picker

    property string selectedDate: ""
    property string placeholderText: i18n("Select date")

    signal dateSelected(string isoDate)

    implicitWidth: Math.max(150, triggerRow.implicitWidth)
    implicitHeight: triggerButton.implicitHeight

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    readonly property string todayIso: formatIso(new Date().getFullYear(), new Date().getMonth(), new Date().getDate())

    readonly property var monthNames: [
        i18n("January"), i18n("February"), i18n("March"), i18n("April"),
        i18n("May"), i18n("June"), i18n("July"), i18n("August"),
        i18n("September"), i18n("October"), i18n("November"), i18n("December")
    ]
    readonly property var weekDays: [
        i18n("Su"), i18n("Mo"), i18n("Tu"), i18n("We"), i18n("Th"), i18n("Fr"), i18n("Sa")
    ]

    function parseIso(str) {
        var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec((str || "").trim());
        if (!m) return null;
        return {
            year: parseInt(m[1], 10),
            month: parseInt(m[2], 10) - 1,
            day: parseInt(m[3], 10)
        };
    }

    function formatIso(y, m, d) {
        var mm = (m + 1 < 10 ? "0" : "") + (m + 1);
        var dd = (d < 10 ? "0" : "") + d;
        return y + "-" + mm + "-" + dd;
    }

    function buildDays(year, month) {
        var firstDow = new Date(year, month, 1).getDay();
        var daysInMonth = new Date(year, month + 1, 0).getDate();
        var daysInPrevMonth = new Date(year, month, 0).getDate();
        var cells = [];
        for (var i = 0; i < 42; ++i) {
            var dayNum;
            var cellYear = year;
            var cellMonth = month;
            var inMonth = true;
            if (i < firstDow) {
                inMonth = false;
                dayNum = daysInPrevMonth - firstDow + 1 + i;
                cellMonth = month - 1;
                if (cellMonth < 0) {
                    cellMonth = 11;
                    cellYear -= 1;
                }
            } else if (i >= firstDow + daysInMonth) {
                inMonth = false;
                dayNum = i - firstDow - daysInMonth + 1;
                cellMonth = month + 1;
                if (cellMonth > 11) {
                    cellMonth = 0;
                    cellYear += 1;
                }
            } else {
                dayNum = i - firstDow + 1;
            }
            cells.push({
                day: dayNum,
                iso: formatIso(cellYear, cellMonth, dayNum),
                inMonth: inMonth
            });
        }
        return cells;
    }

    function stepMonth(delta) {
        var m = viewMonth + delta;
        var y = viewYear;
        while (m < 0) { m += 12; y -= 1; }
        while (m > 11) { m -= 12; y += 1; }
        viewMonth = m;
        viewYear = y;
    }

    function openCalendar() {
        var parsed = parseIso(picker.selectedDate);
        if (parsed) {
            picker.viewYear = parsed.year;
            picker.viewMonth = parsed.month;
        } else {
            var now = new Date();
            picker.viewYear = now.getFullYear();
            picker.viewMonth = now.getMonth();
        }
        calendarPopup.open();
    }

    RowLayout {
        id: triggerRow
        anchors.fill: parent
        spacing: 2

        Controls.Button {
            id: triggerButton
            Layout.fillWidth: true
            icon.name: "view-calendar"
            text: picker.selectedDate.length > 0 ? picker.selectedDate : picker.placeholderText
            onClicked: {
                if (calendarPopup.visible) {
                    calendarPopup.close();
                } else {
                    picker.openCalendar();
                }
            }
        }

        Controls.ToolButton {
            visible: picker.selectedDate.length > 0
            icon.name: "edit-clear"
            implicitWidth: 28
            implicitHeight: triggerButton.implicitHeight
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.text: i18n("Clear date")
            onClicked: picker.dateSelected("")
        }
    }

    Controls.Popup {
        id: calendarPopup
        padding: Kirigami.Units.mediumSpacing
        width: 280
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        x: {
            var pos = picker.mapToItem(null, 0, 0);
            var winW = picker.Window.window ? picker.Window.window.width : 800;
            return (pos.x + width > winW - 8) ? Math.min(0, picker.width - width) : 0;
        }
        y: {
            var pos = picker.mapToItem(null, 0, 0);
            var winH = picker.Window.window ? picker.Window.window.height : 600;
            return (pos.y + picker.height + 320 > winH) ? -implicitHeight - 4 : picker.height + 4;
        }

        background: Rectangle {
            color: Kirigami.Theme.backgroundColor
            border.color: Kirigami.Theme.disabledTextColor
            border.width: 1
            radius: 8
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            // Month / Year Navigation
            RowLayout {
                Layout.fillWidth: true
                spacing: 2

                Controls.ToolButton {
                    text: "«"
                    implicitWidth: 28
                    implicitHeight: 28
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: i18n("Previous year")
                    onClicked: picker.viewYear -= 1
                }
                Controls.ToolButton {
                    text: "‹"
                    implicitWidth: 28
                    implicitHeight: 28
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: i18n("Previous month")
                    onClicked: picker.stepMonth(-1)
                }

                Controls.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: picker.monthNames[picker.viewMonth] + " " + picker.viewYear
                    font.bold: true
                    font.pixelSize: 13
                }

                Controls.ToolButton {
                    text: "›"
                    implicitWidth: 28
                    implicitHeight: 28
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: i18n("Next month")
                    onClicked: picker.stepMonth(1)
                }
                Controls.ToolButton {
                    text: "»"
                    implicitWidth: 28
                    implicitHeight: 28
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: i18n("Next year")
                    onClicked: picker.viewYear += 1
                }
            }

            // Weekday Labels
            GridLayout {
                Layout.fillWidth: true
                columns: 7
                columnSpacing: 2
                rowSpacing: 2

                Repeater {
                    model: picker.weekDays
                    delegate: Controls.Label {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.pixelSize: 11
                        font.bold: true
                        opacity: 0.6
                    }
                }

                // 42 Day Cells
                Repeater {
                    model: picker.buildDays(picker.viewYear, picker.viewMonth)

                    delegate: Rectangle {
                        id: dayCell
                        required property var modelData
                        readonly property bool isSelected: picker.selectedDate === modelData.iso
                        readonly property bool isToday: picker.todayIso === modelData.iso

                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 6
                        color: isSelected
                            ? Kirigami.Theme.highlightColor
                            : (dayMouse.containsMouse ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.16) : "transparent")
                        border.width: isToday && !isSelected ? 1 : 0
                        border.color: Kirigami.Theme.highlightColor

                        Controls.Label {
                            anchors.centerIn: parent
                            text: dayCell.modelData.day
                            font.pixelSize: 12
                            font.bold: dayCell.isSelected || dayCell.isToday
                            color: dayCell.isSelected ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                            opacity: dayCell.isSelected ? 1.0 : (dayCell.modelData.inMonth ? 0.95 : 0.35)
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                picker.dateSelected(dayCell.modelData.iso);
                                calendarPopup.close();
                            }
                        }
                    }
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
                Layout.topMargin: 2
                Layout.bottomMargin: 2
            }

            // Footer Actions
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Controls.ToolButton {
                    text: i18n("Today")
                    onClicked: {
                        picker.dateSelected(picker.todayIso);
                        calendarPopup.close();
                    }
                }

                Item { Layout.fillWidth: true }

                Controls.ToolButton {
                    text: i18n("Clear")
                    enabled: picker.selectedDate.length > 0
                    onClicked: {
                        picker.dateSelected("");
                        calendarPopup.close();
                    }
                }
            }
        }
    }
}
