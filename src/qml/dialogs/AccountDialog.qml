import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var editingAccount: null

    signal accountRenamed(string oldName, string newName)

    title: editingAccount ? qsTr("Edit Account") : qsTr("Add Account")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 420

    onOpened: {
        if (editingAccount) {
            accNameField.text = editingAccount.name || ""
            var idx = accTypeCombo.indexOfValue(editingAccount.accountType)
            accTypeCombo.currentIndex = idx >= 0 ? idx : 0
            balanceField.text = Number(editingAccount.balance || 0).toFixed(2)
        } else {
            accNameField.text = ""
            accTypeCombo.currentIndex = 0
            balanceField.text = ""
        }
        accNameField.forceActiveFocus()
    }

    onClosed: editingAccount = null

    onAccepted: {
        var name = accNameField.text.trim()
        if (name.length === 0) return
        var bal = parseFloat(balanceField.text) || 0.0
        if (editingAccount) {
            var oldName = editingAccount.name
            if (Accounts.updateAccount(editingAccount.accountId, name, accTypeCombo.currentValue, bal)) {
                if (oldName !== name) {
                    Transactions.refresh()
                    dialog.accountRenamed(oldName, name)
                }
            }
        } else {
            Accounts.addAccount(name, accTypeCombo.currentValue, bal)
        }
    }

    bodyContent: [
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Account Name:") }
            TextField {
                id: accNameField
                Layout.fillWidth: true
                placeholderText: {
                    switch (accTypeCombo.currentValue) {
                    case "investment": return qsTr("e.g. Zerodha, Vanguard, Fidelity")
                    case "credit": return qsTr("e.g. Chase Sapphire, SBI Credit Card")
                    case "loan": return qsTr("e.g. Home Mortgage, Auto Loan")
                    case "savings": return qsTr("e.g. Emergency Fund, High Yield Savings")
                    default: return qsTr("e.g. HDFC Checking, ICICI Bank")
                    }
                }
            }

            Label { text: qsTr("Account Type:") }
            AppComboBox {
                id: accTypeCombo
                Layout.fillWidth: true
                textRole: "label"
                valueRole: "id"
                model: [
                    { id: "checking", label: qsTr("Checking / Bank Account") },
                    { id: "savings", label: qsTr("Savings Account") },
                    { id: "investment", label: qsTr("Investment / Brokerage") },
                    { id: "credit", label: qsTr("Credit Card") },
                    { id: "loan", label: qsTr("Loan / Mortgage") }
                ]
            }

            Label {
                text: dialog.editingAccount
                    ? qsTr("Balance (%1):").arg(SettingsMgr.currencySymbol)
                    : qsTr("Starting Balance (%1):").arg(SettingsMgr.currencySymbol)
            }
            TextField {
                id: balanceField
                Layout.fillWidth: true
                placeholderText: "0.00"
                validator: DoubleValidator {}
            }
        }
    ]
}
