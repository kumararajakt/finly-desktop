import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var editingTransaction: null
    property string activeTab: "expense"
    property string loanDirection: "lent"

    readonly property bool isEditing: editingTransaction !== null

    title: isEditing ? qsTr("Edit Transaction") : qsTr("New Transaction")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 520

    onOpened: {
        var accNames = Accounts.accountNames()
        accountCombo.model = accNames
        toAccountCombo.model = accNames
        categoryCombo.model = Categories.categoryNames()
        magicField.text = ""

        if (isEditing) {
            activeTab = editingTransaction.type || "expense"
            loanDirection = editingTransaction.amount < 0 ? "lent" : "received"
            amountField.text = String(Math.abs(editingTransaction.amount))
            payeeField.text = editingTransaction.payee || ""
            dateField.selectedDate = editingTransaction.date || Qt.formatDate(new Date(), "yyyy-MM-dd")
            notesArea.text = editingTransaction.notes || ""
            pendingCheck.checked = (editingTransaction.status === "pending")

            var accIdx = accNames.indexOf(editingTransaction.account)
            if (accIdx >= 0) accountCombo.currentIndex = accIdx
            var toIdx = accNames.indexOf(editingTransaction.toAccount)
            if (toIdx >= 0) toAccountCombo.currentIndex = toIdx
            var catIdx = Categories.categoryNames().indexOf(editingTransaction.category)
            if (catIdx >= 0) categoryCombo.currentIndex = catIdx
        } else {
            activeTab = "expense"
            loanDirection = "lent"
            amountField.text = ""
            payeeField.text = ""
            dateField.selectedDate = Qt.formatDate(new Date(), "yyyy-MM-dd")
            notesArea.text = ""
            pendingCheck.checked = false
            accountCombo.currentIndex = 0
            toAccountCombo.currentIndex = accNames.length > 1 ? 1 : 0
            categoryCombo.currentIndex = 0
        }
        amountField.forceActiveFocus()
    }

    onAccepted: {
        var amt = parseFloat(amountField.text) || 0.0
        if (amt <= 0) return

        var accName = accountCombo.currentText || "Checking"
        var catName = categoryCombo.currentText || "Other"
        var txType = activeTab
        var finalAmt = amt
        var payeeText = payeeField.text.trim()

        if (activeTab === "expense") {
            finalAmt = -Math.abs(amt)
            if (payeeText.length === 0) payeeText = catName
        } else if (activeTab === "income") {
            finalAmt = Math.abs(amt)
            if (payeeText.length === 0) payeeText = catName
        } else if (activeTab === "transfer") {
            finalAmt = -Math.abs(amt)
            catName = "Transfer"
            if (payeeText.length === 0) payeeText = qsTr("Transfer to %1").arg(toAccountCombo.currentText)
        } else if (activeTab === "loan") {
            if (payeeText.length === 0) return
            var lType = loanDirection === "lent" ? "lent" : "borrowed"
            if (isEditing) {
                Loans.addLoanFromTransaction(
                    editingTransaction.id,
                    payeeText,
                    lType,
                    amt,
                    accName,
                    dateField.selectedDate.trim(),
                    notesArea.text.trim()
                )
            } else {
                Loans.addLoan(
                    payeeText,
                    lType,
                    amt,
                    accName,
                    dateField.selectedDate.trim(),
                    "",
                    notesArea.text.trim()
                )
            }
            return
        }

        var payload = {
            id: isEditing ? editingTransaction.id : "",
            date: dateField.selectedDate.trim(),
            payee: payeeText,
            category: catName,
            categoryColor: Categories.colorForCategory(catName),
            account: accName,
            toAccount: activeTab === "transfer" ? toAccountCombo.currentText : "",
            amount: finalAmt,
            type: txType,
            status: pendingCheck.checked ? "pending" : "cleared",
            notes: notesArea.text.trim()
        }

        if (isEditing) {
            Transactions.updateTransaction(payload)
        } else {
            Transactions.addTransaction(payload)
        }
    }

    Connections {
        target: AiSvc
        function onTransactionParsed(txData, error) {
            if (!dialog.opened) return
            if (error && error.length > 0) {
                root.showPassiveNotification(qsTr("Parse error: %1").arg(error))
                return
            }
            if (txData.type) dialog.activeTab = txData.type
            if (txData.amount !== undefined) amountField.text = String(Math.abs(txData.amount))
            if (txData.payee) payeeField.text = txData.payee
            if (txData.date) dateField.selectedDate = txData.date
            if (txData.notes) notesArea.text = txData.notes
            if (txData.category) {
                var cIdx = Categories.categoryNames().indexOf(txData.category)
                if (cIdx >= 0) categoryCombo.currentIndex = cIdx
            }
            if (txData.account) {
                var aIdx = Accounts.accountNames().indexOf(txData.account)
                if (aIdx >= 0) accountCombo.currentIndex = aIdx
            }
        }
    }

    bodyContent: [
        // AI Magic Input
        RowLayout {
            visible: SettingsMgr.aiEnabled && !dialog.isEditing
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            TextField {
                id: magicField
                Layout.fillWidth: true
                placeholderText: qsTr("AI Magic Input: e.g. \"Dinner with Alex for $42\"")
            }
            Button {
                text: AiSvc.busy ? qsTr("Parsing...") : qsTr("Parse")
                icon.source: FinlyTheme.icon("quickopen")
                enabled: !AiSvc.busy && magicField.text.trim().length > 0
                onClicked: AiSvc.parseNaturalLanguageTransaction(magicField.text)
            }
        },

        // Type Tabs
        RowLayout {
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Repeater {
                model: [
                    { id: "expense", label: qsTr("Expense") },
                    { id: "income", label: qsTr("Income") },
                    { id: "transfer", label: qsTr("Transfer") },
                    { id: "loan", label: qsTr("Loan") }
                ]
                delegate: Button {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    checkable: true
                    checked: dialog.activeTab === modelData.id
                    onClicked: dialog.activeTab = modelData.id
                }
            }
        },

        // Loan Direction Toggle
        RowLayout {
            visible: dialog.activeTab === "loan"
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Button {
                Layout.fillWidth: true
                text: qsTr("Money Lent")
                checkable: true
                checked: dialog.loanDirection === "lent"
                onClicked: dialog.loanDirection = "lent"
            }
            Button {
                Layout.fillWidth: true
                text: qsTr("Payment / Borrowed")
                checkable: true
                checked: dialog.loanDirection === "received"
                onClicked: dialog.loanDirection = "received"
            }
        },

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Amount (%1):").arg(SettingsMgr.currencySymbol) }
            TextField {
                id: amountField
                Layout.fillWidth: true
                placeholderText: "0.00"
                validator: DoubleValidator { bottom: 0.01 }
            }

            Label { text: dialog.activeTab === "loan" ? qsTr("Contact:") : qsTr("Payee:") }
            TextField {
                id: payeeField
                Layout.fillWidth: true
                placeholderText: dialog.activeTab === "loan"
                    ? qsTr("e.g. Alex, Sarah")
                    : (dialog.activeTab === "transfer" ? qsTr("e.g. Card bill payment") : qsTr("e.g. Trader Joe's, Employer"))
            }

            Label { text: dialog.activeTab === "transfer" ? qsTr("From Account:") : qsTr("Account:") }
            AppComboBox {
                id: accountCombo
                Layout.fillWidth: true
            }

            Label {
                visible: dialog.activeTab === "transfer"
                text: qsTr("To Account:")
            }
            AppComboBox {
                id: toAccountCombo
                visible: dialog.activeTab === "transfer"
                Layout.fillWidth: true
            }

            Label {
                visible: dialog.activeTab !== "transfer" && dialog.activeTab !== "loan"
                text: qsTr("Category:")
            }
            AppComboBox {
                id: categoryCombo
                visible: dialog.activeTab !== "transfer" && dialog.activeTab !== "loan"
                Layout.fillWidth: true
            }

            Label { text: qsTr("Date:") }
            AppDatePicker {
                id: dateField
                Layout.fillWidth: true
                placeholderText: qsTr("Select date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            Label {
                text: qsTr("Notes:")
                Layout.alignment: Qt.AlignTop
            }
            TextArea {
                id: notesArea
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                placeholderText: qsTr("Add extra context, transaction reference...")
                wrapMode: TextEdit.Wrap
            }

            Item { visible: dialog.activeTab !== "loan" }
            CheckBox {
                id: pendingCheck
                visible: dialog.activeTab !== "loan"
                text: qsTr("Mark as pending")
            }
        }
    ]
}
