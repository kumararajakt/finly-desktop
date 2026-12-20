import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property string frequency: "day"
    property int interval: 1
    property var weekDays: [1]
    property string monthMode: "day"
    property int monthDay: 23
    property string monthWeekOrdinal: "first"
    property int monthWeekDay: 1
    property string timeStr: "12:00"
    property string startsStr: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property string endsMode: "never"
    property string endsDateStr: Qt.formatDate(new Date(), "yyyy-MM-dd")
    property int endsCount: 1

    signal scheduleSaved(var scheduleConfig)

    title: qsTr("Repeat Reminder")
    standardButtons: Dialog.NoButton
    preferredWidth: 440

    function loadFromConfig(cfg) {
        frequency = cfg.frequency || "day"
        interval = cfg.interval || 1
        weekDays = cfg.weekDays ? cfg.weekDays.slice() : [1]
        monthMode = cfg.monthMode || "day"
        monthDay = cfg.monthDay || new Date().getDate()
        monthWeekOrdinal = cfg.monthWeekOrdinal || "first"
        monthWeekDay = cfg.monthWeekDay !== undefined ? cfg.monthWeekDay : 1
        timeStr = cfg.time || "12:00"
        startsStr = cfg.starts || Qt.formatDate(new Date(), "yyyy-MM-dd")
        endsMode = cfg.endsMode || "never"
        endsDateStr = cfg.endsDate || Qt.formatDate(new Date(), "yyyy-MM-dd")
        endsCount = cfg.endsCount || 1
    }

    function hasWeekDay(dayIdx) {
        return weekDays.indexOf(dayIdx) !== -1
    }

    function toggleWeekDay(dayIdx) {
        var copy = weekDays.slice()
        var pos = copy.indexOf(dayIdx)
        if (pos === -1) {
            copy.push(dayIdx)
        } else if (copy.length > 1) {
            copy.splice(pos, 1)
        }
        copy.sort(function(a, b) { return a - b })
        weekDays = copy
    }

    bodyContent: [
        // Top 4-Tab Bar: Day | Week | Month | Year
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: [
                    { id: "day", label: qsTr("Day") },
                    { id: "week", label: qsTr("Week") },
                    { id: "month", label: qsTr("Month") },
                    { id: "year", label: qsTr("Year") }
                ]
                delegate: Button {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    checkable: true
                    checked: dialog.frequency === modelData.id
                    onClicked: dialog.frequency = modelData.id
                }
            }
        },

        // Week Tab
        ColumnLayout {
            visible: dialog.frequency === "week"
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Label { text: qsTr("On"); font.bold: true }
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: [
                        { id: 0, label: qsTr("Sun") },
                        { id: 1, label: qsTr("Mon") },
                        { id: 2, label: qsTr("Tue") },
                        { id: 3, label: qsTr("Wed") },
                        { id: 4, label: qsTr("Thu") },
                        { id: 5, label: qsTr("Fri") },
                        { id: 6, label: qsTr("Sat") }
                    ]
                    delegate: Button {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        checkable: true
                        checked: dialog.hasWeekDay(modelData.id)
                        onClicked: dialog.toggleWeekDay(modelData.id)
                    }
                }
            }
        },

        // Month Tab
        ColumnLayout {
            visible: dialog.frequency === "month"
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                RadioButton {
                    text: qsTr("On day")
                    checked: dialog.monthMode === "day"
                    onClicked: dialog.monthMode = "day"
                }
                AppComboBox {
                    enabled: dialog.monthMode === "day"
                    model: {
                        var arr = []
                        for (var d = 1; d <= 31; ++d) arr.push(d)
                        return arr
                    }
                    currentIndex: Math.max(0, dialog.monthDay - 1)
                    onActivated: dialog.monthDay = currentIndex + 1
                }
            }

            RowLayout {
                Layout.fillWidth: true
                RadioButton {
                    text: qsTr("On the")
                    checked: dialog.monthMode === "weekday"
                    onClicked: dialog.monthMode = "weekday"
                }
                AppComboBox {
                    enabled: dialog.monthMode === "weekday"
                    textRole: "label"
                    valueRole: "id"
                    model: [
                        { id: "first", label: qsTr("first") },
                        { id: "second", label: qsTr("second") },
                        { id: "third", label: qsTr("third") },
                        { id: "fourth", label: qsTr("fourth") },
                        { id: "last", label: qsTr("last") }
                    ]
                    currentIndex: Math.max(0, ["first", "second", "third", "fourth", "last"].indexOf(dialog.monthWeekOrdinal))
                    onActivated: dialog.monthWeekOrdinal = currentValue
                }
                AppComboBox {
                    enabled: dialog.monthMode === "weekday"
                    textRole: "label"
                    valueRole: "id"
                    model: [
                        { id: 1, label: qsTr("Monday") },
                        { id: 2, label: qsTr("Tuesday") },
                        { id: 3, label: qsTr("Wednesday") },
                        { id: 4, label: qsTr("Thursday") },
                        { id: 5, label: qsTr("Friday") },
                        { id: 6, label: qsTr("Saturday") },
                        { id: 0, label: qsTr("Sunday") }
                    ]
                    currentIndex: {
                        var order = [1, 2, 3, 4, 5, 6, 0]
                        return Math.max(0, order.indexOf(dialog.monthWeekDay))
                    }
                    onActivated: dialog.monthWeekDay = currentValue
                }
            }
        },

        // Every N day/week/month/year
        RowLayout {
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Label { text: qsTr("Every"); Layout.preferredWidth: 55 }
            SpinBox {
                from: 1
                to: 365
                value: dialog.interval
                onValueModified: dialog.interval = value
            }
            Label {
                text: {
                    switch (dialog.frequency) {
                    case "week": return qsTr("week")
                    case "month": return qsTr("month")
                    case "year": return qsTr("year")
                    default: return qsTr("day")
                    }
                }
            }
        },

        AppSeparator {},

        // At & Starts
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("At") }
            TextField {
                Layout.fillWidth: true
                text: dialog.timeStr
                placeholderText: "12:00"
                onTextChanged: dialog.timeStr = text
            }

            Label { text: qsTr("Starts") }
            AppDatePicker {
                Layout.fillWidth: true
                selectedDate: dialog.startsStr
                placeholderText: qsTr("Select start date")
                onDateSelected: (isoDate) => dialog.startsStr = isoDate
            }
        },

        // Ends
        ColumnLayout {
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Label { text: qsTr("Ends"); font.bold: true }

            RadioButton {
                text: qsTr("Never")
                checked: dialog.endsMode === "never"
                onClicked: dialog.endsMode = "never"
            }

            RowLayout {
                RadioButton {
                    text: qsTr("On")
                    checked: dialog.endsMode === "on"
                    onClicked: dialog.endsMode = "on"
                }
                AppDatePicker {
                    enabled: dialog.endsMode === "on"
                    selectedDate: dialog.endsDateStr
                    placeholderText: qsTr("Select end date")
                    onDateSelected: (isoDate) => dialog.endsDateStr = isoDate
                }
            }

            RowLayout {
                RadioButton {
                    text: qsTr("After")
                    checked: dialog.endsMode === "after"
                    onClicked: dialog.endsMode = "after"
                }
                SpinBox {
                    enabled: dialog.endsMode === "after"
                    from: 1
                    to: 999
                    value: dialog.endsCount
                    onValueModified: dialog.endsCount = value
                }
                Label {
                    enabled: dialog.endsMode === "after"
                    text: qsTr("occurrence")
                }
            }
        },

        // Footer Cancel / Save
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Button {
                text: qsTr("Cancel")
                onClicked: dialog.close()
            }
            Button {
                text: qsTr("Save")
                highlighted: true
                onClicked: {
                    dialog.scheduleSaved({
                        frequency: dialog.frequency,
                        interval: dialog.interval,
                        weekDays: dialog.weekDays,
                        monthMode: dialog.monthMode,
                        monthDay: dialog.monthDay,
                        monthWeekOrdinal: dialog.monthWeekOrdinal,
                        monthWeekDay: dialog.monthWeekDay,
                        time: dialog.timeStr.trim(),
                        starts: dialog.startsStr.trim(),
                        endsMode: dialog.endsMode,
                        endsDate: dialog.endsDateStr.trim(),
                        endsCount: dialog.endsCount,
                        resetOccurrences: true
                    })
                    dialog.close()
                }
            }
        }
    ]
}
