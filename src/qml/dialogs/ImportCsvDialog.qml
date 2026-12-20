import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "../components"

Dialog {
    id: dialog

    property int step: 0
    property string fileName: ""
    property var csvHeaders: []
    property var csvRows: []
    property string sampleText: ""
    property bool showSample: false

    property string accountSource: "fixed"
    property string categorySource: "auto"
    property string amountMode: "single"

    property var mappedRows: []
    property int duplicateCount: 0
    property string previewSearch: ""
    property string previewFilter: "all"

    title: qsTr("Import Transactions (CSV)")
    modal: true
    anchors.centerIn: Overlay.overlay
    standardButtons: Dialog.NoButton
    width: Math.min(820, Overlay.overlay ? Overlay.overlay.width - 32 : 820)
    height: Math.min(620, Overlay.overlay ? Overlay.overlay.height - 48 : 620)
    padding: FinlyTheme.largeSpacing

    FileDialog {
        id: csvOpenDialog
        title: qsTr("Select CSV Statement")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("CSV Files (*.csv)"), qsTr("All Files (*)")]
        onAccepted: dialog.loadCsvFromPath(selectedFile.toString())
    }

    function pickAndLoadCsv() {
        csvOpenDialog.open()
    }

    function loadCsvFromPath(path) {
        if (!path || path.length === 0) return
        var res = CsvSvc.parseCsvFile(path)
        if (!res.ok) {
            root.showPassiveNotification(qsTr("CSV Error: %1").arg(res.error))
            return
        }
        fileName = res.fileName
        csvHeaders = res.headers
        csvRows = res.rows
        sampleText = res.sampleText
        step = 0

        dateColCombo.model = csvHeaders
        payeeColCombo.model = csvHeaders
        notesColCombo.model = [""].concat(csvHeaders)
        accountColCombo.model = csvHeaders
        fixedAccountCombo.model = Accounts.accountNames()
        categoryColCombo.model = csvHeaders

        singleAmountColCombo.model = csvHeaders
        debitColCombo.model = csvHeaders
        creditColCombo.model = csvHeaders
        typeModeAmountColCombo.model = csvHeaders
        typeColCombo.model = csvHeaders

        var hasDebit = -1
        var hasCredit = -1
        var hasTypeCol = -1
        var hasCategoryCol = -1
        for (var i = 0; i < csvHeaders.length; ++i) {
            var h = csvHeaders[i].toLowerCase()
            if (h.indexOf("date") !== -1) dateColCombo.currentIndex = i
            if (h.indexOf("payee") !== -1 || h.indexOf("desc") !== -1 || h.indexOf("merchant") !== -1 || h.indexOf("narration") !== -1) payeeColCombo.currentIndex = i
            if (h.indexOf("note") !== -1 || h.indexOf("memo") !== -1 || h.indexOf("remark") !== -1) notesColCombo.currentIndex = i + 1
            if (h.indexOf("account") !== -1) accountColCombo.currentIndex = i
            if (h.indexOf("category") !== -1) {
                categoryColCombo.currentIndex = i
                hasCategoryCol = i
            }
            if (h.indexOf("amount") !== -1 || h.indexOf("value") !== -1) {
                singleAmountColCombo.currentIndex = i
                typeModeAmountColCombo.currentIndex = i
            }
            if (h.indexOf("debit") !== -1 || h.indexOf("withdrawal") !== -1 || h === "dr") hasDebit = i
            if (h.indexOf("credit") !== -1 || h.indexOf("deposit") !== -1 || h === "cr") hasCredit = i
            if (h === "type" || h.indexOf("dr/cr") !== -1 || h.indexOf("cr/dr") !== -1) hasTypeCol = i
        }

        categorySource = hasCategoryCol >= 0 ? "column" : "auto"

        if (hasDebit >= 0 && hasCredit >= 0) {
            amountMode = "double"
            debitColCombo.currentIndex = hasDebit
            creditColCombo.currentIndex = hasCredit
        } else if (hasTypeCol >= 0) {
            amountMode = "type_column"
            typeColCombo.currentIndex = hasTypeCol
        } else {
            amountMode = "single"
        }
    }

    function parseNumber(val) {
        var s = String(val || "").replace(/[^0-9.\-]/g, "")
        return parseFloat(s) || 0.0
    }

    function buildPreviewRows() {
        var out = []
        var dupCount = 0
        var dCol = dateColCombo.currentText
        var pCol = payeeColCombo.currentText
        var nCol = notesColCombo.currentText

        for (var i = 0; i < csvRows.length; ++i) {
            var r = csvRows[i]
            var amt = 0.0

            if (amountMode === "single") {
                amt = parseNumber(r[singleAmountColCombo.currentText])
                if (invertSignCheck.checked) amt = -amt
            } else if (amountMode === "double") {
                var deb = Math.abs(parseNumber(r[debitColCombo.currentText]))
                var cred = Math.abs(parseNumber(r[creditColCombo.currentText]))
                amt = cred > 0 ? cred : (deb > 0 ? -deb : 0.0)
            } else if (amountMode === "type_column") {
                var rawA = Math.abs(parseNumber(r[typeModeAmountColCombo.currentText]))
                var tVal = String(r[typeColCombo.currentText] || "").toLowerCase().trim()
                var credList = creditIndField.text.toLowerCase().split(",")
                var debList = debitIndField.text.toLowerCase().split(",")
                var isCredit = credList.some(function(ind) { return ind.trim().length > 0 && tVal.indexOf(ind.trim()) !== -1 })
                var isDebit = debList.some(function(ind) { return ind.trim().length > 0 && tVal.indexOf(ind.trim()) !== -1 })
                amt = isCredit && !isDebit ? rawA : -rawA
            }

            var payee = String(r[pCol] || "Imported").trim()
            var notes = nCol.length > 0 ? String(r[nCol] || "").trim() : ""
            var acc = accountSource === "column"
                ? String(r[accountColCombo.currentText] || "Checking").trim()
                : (fixedAccountCombo.currentText || "Checking")
            var cat = categorySource === "column"
                ? (String(r[categoryColCombo.currentText] || "").trim() || CsvSvc.guessCategory(payee, notes))
                : CsvSvc.guessCategory(payee, notes)
            var normDate = CsvSvc.normalizeDate(String(r[dCol] || ""), dateFormatCombo.currentValue)
            var isDup = Transactions.isDuplicateTransaction(normDate, amt, payee, acc)
            if (isDup) ++dupCount

            out.push({
                id: "imp-" + i,
                selected: amt !== 0 && !isDup,
                duplicate: isDup,
                date: normDate,
                payee: payee,
                category: cat,
                categoryColor: Categories.colorForCategory(cat),
                account: acc,
                toAccount: "",
                amount: amt,
                type: amt >= 0 ? "income" : "expense",
                status: statusCombo.currentValue,
                notes: notes
            })
        }
        duplicateCount = dupCount
        mappedRows = out
        step = 1
    }

    function filteredPreviewRows() {
        var q = previewSearch.toLowerCase().trim()
        return mappedRows.filter(function(r) {
            if (previewFilter === "expense" && r.amount >= 0) return false
            if (previewFilter === "income" && r.amount < 0) return false
            if (q.length > 0) {
                return r.payee.toLowerCase().indexOf(q) !== -1
                    || r.category.toLowerCase().indexOf(q) !== -1
                    || r.account.toLowerCase().indexOf(q) !== -1
            }
            return true
        })
    }

    Connections {
        target: AiSvc
        function onBatchCategorized(categoryById, error) {
            if (error && error.length > 0) {
                root.showPassiveNotification(qsTr("AI Categorize Error: %1").arg(error))
                return
            }
            var copy = dialog.mappedRows.slice()
            for (var i = 0; i < copy.length; ++i) {
                var cat = categoryById[copy[i].id]
                if (cat && cat.length > 0) {
                    copy[i].category = cat
                    copy[i].categoryColor = Categories.colorForCategory(cat)
                }
            }
            dialog.mappedRows = copy
            root.showPassiveNotification(qsTr("AI categorization complete"))
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: FinlyTheme.mediumSpacing

        // Header Stepper & File Picker
        RowLayout {
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Button {
                text: qsTr("1. Review & Map")
                checkable: true
                checked: dialog.step === 0
                onClicked: dialog.step = 0
            }
            Button {
                text: qsTr("2. Preview (%1)").arg(dialog.mappedRows.length)
                checkable: true
                enabled: dialog.csvRows.length > 0
                checked: dialog.step === 1
                onClicked: dialog.buildPreviewRows()
            }
            Item { Layout.fillWidth: true }
            Button {
                text: dialog.fileName.length > 0 ? dialog.fileName : qsTr("Choose CSV File...")
                icon.source: FinlyTheme.icon("document-open")
                onClicked: dialog.pickAndLoadCsv()
            }
        }

        // Step 1: Review & Map
        ScrollView {
            visible: dialog.step === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: FinlyTheme.mediumSpacing

                AppPlaceholder {
                    visible: dialog.csvRows.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: FinlyTheme.gridUnit * 3
                    iconName: "document-import"
                    text: qsTr("Select a CSV bank statement")
                    helpfulAction: Action {
                        text: qsTr("Choose CSV File...")
                        icon.source: FinlyTheme.icon("document-open")
                        onTriggered: dialog.pickAndLoadCsv()
                    }
                }

                ColumnLayout {
                    visible: dialog.csvRows.length > 0
                    Layout.fillWidth: true
                    spacing: FinlyTheme.mediumSpacing

                    RowLayout {
                        Label { text: qsTr("Loaded %1 rows from %2").arg(dialog.csvRows.length).arg(dialog.fileName); font.bold: true }
                        ToolButton {
                            text: dialog.showSample ? qsTr("Hide sample") : qsTr("Show sample")
                            onClicked: dialog.showSample = !dialog.showSample
                        }
                    }

                    AppCard {
                        visible: dialog.showSample && dialog.csvHeaders.length > 0
                        Layout.fillWidth: true

                        contentItem: ScrollView {
                            Layout.fillWidth: true
                            implicitHeight: Math.min(180, sampleTableCol.implicitHeight + 8)
                            clip: true

                            ColumnLayout {
                                id: sampleTableCol
                                spacing: 0

                                RowLayout {
                                    spacing: FinlyTheme.mediumSpacing
                                    Repeater {
                                        model: dialog.csvHeaders
                                        delegate: Label {
                                            required property string modelData
                                            Layout.preferredWidth: 130
                                            text: modelData
                                            font.bold: true
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                AppSeparator {
                                    Layout.topMargin: 4
                                    Layout.bottomMargin: 4
                                }

                                Repeater {
                                    model: dialog.csvRows.slice(0, 4)
                                    delegate: ColumnLayout {
                                        id: sampleRowDelegate
                                        required property var modelData
                                        spacing: 0

                                        RowLayout {
                                            spacing: FinlyTheme.mediumSpacing
                                            Repeater {
                                                model: dialog.csvHeaders
                                                delegate: Label {
                                                    required property string modelData
                                                    Layout.preferredWidth: 130
                                                    text: String(sampleRowDelegate.modelData[modelData] || "")
                                                    font.pixelSize: 11
                                                    opacity: 0.85
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }

                                        AppSeparator {
                                            Layout.topMargin: 3
                                            Layout.bottomMargin: 3
                                            opacity: 0.4
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Core Column Mapping
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: FinlyTheme.mediumSpacing
                        rowSpacing: FinlyTheme.smallSpacing

                        Label { text: qsTr("Date Column:") }
                        AppComboBox { id: dateColCombo; Layout.fillWidth: true }

                        Label { text: qsTr("Date Format:") }
                        AppComboBox {
                            id: dateFormatCombo
                            Layout.fillWidth: true
                            textRole: "label"
                            valueRole: "id"
                            model: [
                                { id: "auto", label: qsTr("Auto-detect") },
                                { id: "YYYY-MM-DD", label: "YYYY-MM-DD" },
                                { id: "DD/MM/YYYY", label: "DD/MM/YYYY" },
                                { id: "MM/DD/YYYY", label: "MM/DD/YYYY" }
                            ]
                        }

                        Label { text: qsTr("Payee Column:") }
                        AppComboBox { id: payeeColCombo; Layout.fillWidth: true }

                        Label { text: qsTr("Notes Column:") }
                        AppComboBox { id: notesColCombo; emptyItemText: qsTr("(None)"); Layout.fillWidth: true }

                        Label { text: qsTr("Account Source:") }
                        RowLayout {
                            RadioButton {
                                text: qsTr("Specific Account")
                                checked: dialog.accountSource === "fixed"
                                onClicked: dialog.accountSource = "fixed"
                            }
                            RadioButton {
                                text: qsTr("From CSV Column")
                                checked: dialog.accountSource === "column"
                                onClicked: dialog.accountSource = "column"
                            }
                        }

                        Label { visible: dialog.accountSource === "fixed"; text: qsTr("Target Account:") }
                        AppComboBox { id: fixedAccountCombo; visible: dialog.accountSource === "fixed"; Layout.fillWidth: true }

                        Label { visible: dialog.accountSource === "column"; text: qsTr("Account Column:") }
                        AppComboBox { id: accountColCombo; visible: dialog.accountSource === "column"; Layout.fillWidth: true }

                        Label { text: qsTr("Category Source:") }
                        RowLayout {
                            RadioButton {
                                text: qsTr("Smart Auto")
                                checked: dialog.categorySource === "auto"
                                onClicked: dialog.categorySource = "auto"
                            }
                            RadioButton {
                                text: qsTr("CSV Column")
                                checked: dialog.categorySource === "column"
                                onClicked: dialog.categorySource = "column"
                            }
                        }

                        Label { visible: dialog.categorySource === "column"; text: qsTr("Category Column:") }
                        AppComboBox { id: categoryColCombo; visible: dialog.categorySource === "column"; Layout.fillWidth: true }

                        Label { text: qsTr("Default Status:") }
                        AppComboBox {
                            id: statusCombo
                            Layout.fillWidth: true
                            textRole: "label"
                            valueRole: "id"
                            model: [
                                { id: "cleared", label: qsTr("Cleared") },
                                { id: "pending", label: qsTr("Pending") },
                                { id: "reconciled", label: qsTr("Reconciled") }
                            ]
                        }
                    }

                    // Amount Mapping Modes
                    AppCard {
                        Layout.fillWidth: true
                        contentItem: ColumnLayout {
                            spacing: FinlyTheme.smallSpacing

                            RowLayout {
                                Layout.fillWidth: true
                                Label { Layout.fillWidth: true; text: qsTr("Amount Mapping"); font.bold: true }
                                Button {
                                    text: qsTr("Single Column")
                                    checkable: true
                                    checked: dialog.amountMode === "single"
                                    onClicked: dialog.amountMode = "single"
                                }
                                Button {
                                    text: qsTr("Debit / Credit")
                                    checkable: true
                                    checked: dialog.amountMode === "double"
                                    onClicked: dialog.amountMode = "double"
                                }
                                Button {
                                    text: qsTr("Type Column")
                                    checkable: true
                                    checked: dialog.amountMode === "type_column"
                                    onClicked: dialog.amountMode = "type_column"
                                }
                            }

                            GridLayout {
                                visible: dialog.amountMode === "single"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: FinlyTheme.mediumSpacing
                                rowSpacing: FinlyTheme.smallSpacing

                                Label { text: qsTr("Amount Column:") }
                                AppComboBox { id: singleAmountColCombo; Layout.fillWidth: true }
                                Item {}
                                CheckBox { id: invertSignCheck; text: qsTr("Invert sign (positive values are expenses)") }
                            }

                            GridLayout {
                                visible: dialog.amountMode === "double"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: FinlyTheme.mediumSpacing
                                rowSpacing: FinlyTheme.smallSpacing

                                Label { text: qsTr("Debit / Withdrawal Column:") }
                                AppComboBox { id: debitColCombo; Layout.fillWidth: true }
                                Label { text: qsTr("Credit / Deposit Column:") }
                                AppComboBox { id: creditColCombo; Layout.fillWidth: true }
                            }

                            GridLayout {
                                visible: dialog.amountMode === "type_column"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: FinlyTheme.mediumSpacing
                                rowSpacing: FinlyTheme.smallSpacing

                                Label { text: qsTr("Amount Column:") }
                                AppComboBox { id: typeModeAmountColCombo; Layout.fillWidth: true }
                                Label { text: qsTr("Dr/Cr Type Column:") }
                                AppComboBox { id: typeColCombo; Layout.fillWidth: true }
                                Label { text: qsTr("Credit Indicators:") }
                                TextField { id: creditIndField; Layout.fillWidth: true; text: "credit,cr,deposit,income" }
                                Label { text: qsTr("Debit Indicators:") }
                                TextField { id: debitIndField; Layout.fillWidth: true; text: "debit,dr,withdrawal,expense" }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: FinlyTheme.smallSpacing
                        Item { Layout.fillWidth: true }
                        Button {
                            text: qsTr("Cancel")
                            icon.source: FinlyTheme.icon("dialog-cancel")
                            onClicked: dialog.close()
                        }
                        Button {
                            text: qsTr("Continue to Preview →")
                            highlighted: true
                            onClicked: dialog.buildPreviewRows()
                        }
                    }
                }
            }
        }

        // Step 2: Preview
        ColumnLayout {
            visible: dialog.step === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: FinlyTheme.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: FinlyTheme.smallSpacing

                AppSearchField {
                    Layout.fillWidth: true
                    placeholderText: qsTr("Search preview records...")
                    onTextChanged: dialog.previewSearch = text
                }

                Button {
                    text: qsTr("All")
                    checkable: true
                    checked: dialog.previewFilter === "all"
                    onClicked: dialog.previewFilter = "all"
                }
                Button {
                    text: qsTr("Expense")
                    checkable: true
                    checked: dialog.previewFilter === "expense"
                    onClicked: dialog.previewFilter = "expense"
                }
                Button {
                    text: qsTr("Income")
                    checkable: true
                    checked: dialog.previewFilter === "income"
                    onClicked: dialog.previewFilter = "income"
                }

                Button {
                    visible: SettingsMgr.aiEnabled
                    text: qsTr("AI Smart Categorize")
                    icon.source: FinlyTheme.icon("quickopen")
                    enabled: !AiSvc.busy && dialog.mappedRows.length > 0
                    onClicked: {
                        var batch = dialog.mappedRows.map(function(r) {
                            return { id: r.id, payee: r.payee, notes: r.notes }
                        })
                        AiSvc.smartCategorizeBatch(batch)
                    }
                }
            }

            AppInlineMessage {
                visible: dialog.duplicateCount > 0
                Layout.fillWidth: true
                type: AppInlineMessage.Warning
                text: qsTr("%1 possible duplicate transaction(s) detected and unchecked. You can still re-check any row to import it.").arg(dialog.duplicateCount)
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    model: dialog.filteredPreviewRows()
                    delegate: RowLayout {
                        required property var modelData
                        width: ListView.view.width
                        spacing: FinlyTheme.smallSpacing

                        CheckBox {
                            checked: modelData.selected
                            onToggled: {
                                var copy = dialog.mappedRows.slice()
                                for (var i = 0; i < copy.length; ++i) {
                                    if (copy[i].id === modelData.id) {
                                        copy[i].selected = checked
                                        break
                                    }
                                }
                                dialog.mappedRows = copy
                            }
                        }
                        Label { text: modelData.date; Layout.preferredWidth: 85; font.pixelSize: 11 }
                        Label { text: modelData.payee; Layout.fillWidth: true; elide: Text.ElideRight }
                        Label {
                            visible: !!modelData.duplicate
                            text: qsTr("DUP")
                            font.pixelSize: 10
                            font.bold: true
                            color: FinlyTheme.neutralTextColor
                        }
                        Label { text: modelData.account; Layout.preferredWidth: 100; font.pixelSize: 11; opacity: 0.75; elide: Text.ElideRight }
                        AppComboBox {
                            id: rowCatCombo
                            Layout.preferredWidth: 130
                            model: {
                                var names = Categories.categoryNames()
                                if (modelData.category && names.indexOf(modelData.category) === -1) {
                                    names = [modelData.category].concat(names)
                                }
                                return names
                            }
                            currentIndex: Math.max(0, model.indexOf(modelData.category))
                            onActivated: {
                                var copy = dialog.mappedRows.slice()
                                for (var i = 0; i < copy.length; ++i) {
                                    if (copy[i].id === modelData.id) {
                                        copy[i].category = currentText
                                        copy[i].categoryColor = Categories.colorForCategory(currentText)
                                        break
                                    }
                                }
                                dialog.mappedRows = copy
                            }
                        }
                        Label {
                            text: root.formatMoney(modelData.amount)
                            Layout.preferredWidth: 90
                            font.bold: true
                            color: modelData.amount >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Button {
                    text: qsTr("← Back to Mapping")
                    onClicked: dialog.step = 0
                }
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Cancel")
                    icon.source: FinlyTheme.icon("dialog-cancel")
                    onClicked: dialog.close()
                }
                Button {
                    text: qsTr("Import %1 Transactions").arg(dialog.mappedRows.filter(function(r) { return r.selected }).length)
                    icon.source: FinlyTheme.icon("dialog-ok-apply")
                    highlighted: true
                    onClicked: {
                        var toImport = dialog.mappedRows.filter(function(r) { return r.selected }).map(function(r) {
                            return {
                                date: r.date,
                                payee: r.payee,
                                category: r.category,
                                categoryColor: r.categoryColor,
                                account: r.account,
                                toAccount: r.toAccount,
                                amount: r.amount,
                                type: r.type,
                                status: r.status,
                                notes: r.notes
                            }
                        })
                        if (toImport.length === 0) return
                        var count = Transactions.importTransactions(toImport)
                        if (count > 0) {
                            root.showPassiveNotification(qsTr("Imported %1 transactions").arg(count))
                            dialog.close()
                        } else {
                            root.showPassiveNotification(qsTr("Failed to import transactions"))
                        }
                    }
                }
            }
        }
    }
}
