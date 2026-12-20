import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: picker

    property string selectedDate: ""
    property string placeholderText: qsTr("Select date")

    signal dateSelected(string isoDate)

    implicitWidth: Math.max(150, triggerRow.implicitWidth)
    implicitHeight: triggerButton.implicitHeight

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    readonly property string todayIso: formatIso(new Date().getFullYear(), new Date().getMonth(), new Date().getDate())

    readonly property var monthNames: [
        qsTr("January"), qsTr("February"), qsTr("March"), qsTr("April"),
        qsTr("May"), qsTr("June"), qsTr("July"), qsTr("August"),
        qsTr("September"), qsTr("October"), qsTr("November"), qsTr("December")
    ]
    readonly property var weekDays: [
        qsTr("Su"), qsTr("Mo"), qsTr("Tu"), qsTr("We"), qsTr("Th"), qsTr("Fr"), qsTr("Sa")
    ]

    function parseIso(str) {
        var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec((str || "").trim())
        if (!m) return null
        return {
            year: parseInt(m[1], 10),
            month: parseInt(m[2], 10) - 1,
            day: parseInt(m[3], 10)
        }
    }

    function formatIso(y, m, d) {
        var mm = (m + 1 < 10 ? "0" : "") + (m + 1)
        var dd = (d < 10 ? "0" : "") + d
        return y + "-" + mm + "-" + dd
    }

    function buildDays(year, month) {
        var firstDow = new Date(year, month, 1).getDay()
        var daysInMonth = new Date(year, month + 1, 0).getDate()
        var daysInPrevMonth = new Date(year, month, 0).getDate()
        var cells = []
        for (var i = 0; i < 42; ++i) {
            var dayNum
            var cellYear = year
            var cellMonth = month
            var inMonth = true
            if (i < firstDow) {
                inMonth = false
                dayNum = daysInPrevMonth - firstDow + 1 + i
                cellMonth = month - 1
                if (cellMonth < 0) {
                    cellMonth = 11
                    cellYear -= 1
                }
            } else if (i >= firstDow + daysInMonth) {
                inMonth = false
                dayNum = i - firstDow - daysInMonth + 1
                cellMonth = month + 1
                if (cellMonth > 11) {
                    cellMonth = 0
                    cellYear += 1
                }
            } else {
                dayNum = i - firstDow + 1
            }
            cells.push({
                day: dayNum,
                iso: formatIso(cellYear, cellMonth, dayNum),
                inMonth: inMonth
            })
        }
        return cells
    }

    function stepMonth(delta) {
        var m = viewMonth + delta
        var y = viewYear
        while (m < 0) { m += 12; y -= 1 }
        while (m > 11) { m -= 12; y += 1 }
        viewMonth = m
        viewYear = y
    }

    function openCalendar() {
        var parsed = parseIso(picker.selectedDate)
        if (parsed) {
            picker.viewYear = parsed.year
            picker.viewMonth = parsed.month
        } else {
            var now = new Date()
            picker.viewYear = now.getFullYear()
            picker.viewMonth = now.getMonth()
        }
        calendarPopup.open()
    }

    RowLayout {
        id: triggerRow
        anchors.fill: parent
        spacing: 2

        Button {
            id: triggerButton
            Layout.fillWidth: true
            icon.source: FinlyTheme.icon("view-calendar")
            text: picker.selectedDate.length > 0 ? picker.selectedDate : picker.placeholderText
            onClicked: {
                if (calendarPopup.visible) {
                    calendarPopup.close()
                } else {
                    picker.openCalendar()
                }
            }
        }

        ToolButton {
            visible: picker.selectedDate.length > 0
            icon.source: FinlyTheme.icon("edit-clear")
            implicitWidth: 28
            implicitHeight: triggerButton.implicitHeight
            ToolTip.visible: hovered
            ToolTip.text: qsTr("Clear date")
            onClicked: picker.dateSelected("")
        }
    }

    Popup {
        id: calendarPopup
        padding: FinlyTheme.mediumSpacing
        width: 280
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        x: {
            var pos = picker.mapToItem(null, 0, 0)
            var winW = picker.Window.window ? picker.Window.window.width : 800
            return (pos.x + width > winW - 8) ? Math.min(0, picker.width - width) : 0
        }
        y: {
            var pos = picker.mapToItem(null, 0, 0)
            var winH = picker.Window.window ? picker.Window.window.height : 600
            return (pos.y + picker.height + 320 > winH) ? -implicitHeight - 4 : picker.height + 4
        }

        background: Rectangle {
            color: FinlyTheme.cardColor
            border.color: FinlyTheme.borderColor
            border.width: 1
            radius: 8
        }

        contentItem: ColumnLayout {
            spacing: FinlyTheme.smallSpacing

            // Month / Year Navigation
            RowLayout {
                Layout.fillWidth: true
                spacing: 2

                ToolButton {
                    text: "«"
                    implicitWidth: 28
                    implicitHeight: 28
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Previous year")
                    onClicked: picker.viewYear -= 1
                }
                ToolButton {
                    text: "‹"
                    implicitWidth: 28
                    implicitHeight: 28
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Previous month")
                    onClicked: picker.stepMonth(-1)
                }

                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: picker.monthNames[picker.viewMonth] + " " + picker.viewYear
                    font.bold: true
                    font.pixelSize: 13
                }

                ToolButton {
                    text: "›"
                    implicitWidth: 28
                    implicitHeight: 28
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Next month")
                    onClicked: picker.stepMonth(1)
                }
                ToolButton {
                    text: "»"
                    implicitWidth: 28
                    implicitHeight: 28
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Next year")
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
                    delegate: Label {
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
                            ? FinlyTheme.highlightColor
                            : (dayMouse.containsMouse ? Qt.rgba(FinlyTheme.highlightColor.r, FinlyTheme.highlightColor.g, FinlyTheme.highlightColor.b, 0.16) : "transparent")
                        border.width: isToday && !isSelected ? 1 : 0
                        border.color: FinlyTheme.highlightColor

                        Label {
                            anchors.centerIn: parent
                            text: dayCell.modelData.day
                            font.pixelSize: 12
                            font.bold: dayCell.isSelected || dayCell.isToday
                            color: dayCell.isSelected ? FinlyTheme.highlightedTextColor : FinlyTheme.textColor
                            opacity: dayCell.isSelected ? 1.0 : (dayCell.modelData.inMonth ? 0.95 : 0.35)
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                picker.dateSelected(dayCell.modelData.iso)
                                calendarPopup.close()
                            }
                        }
                    }
                }
            }

            AppSeparator {
                Layout.topMargin: 2
                Layout.bottomMargin: 2
            }

            // Footer Actions
            RowLayout {
                Layout.fillWidth: true
                spacing: FinlyTheme.smallSpacing

                ToolButton {
                    text: qsTr("Today")
                    onClicked: {
                        picker.dateSelected(picker.todayIso)
                        calendarPopup.close()
                    }
                }

                Item { Layout.fillWidth: true }

                ToolButton {
                    text: qsTr("Clear")
                    enabled: picker.selectedDate.length > 0
                    onClicked: {
                        picker.dateSelected("")
                        calendarPopup.close()
                    }
                }
            }
        }
    }
}
