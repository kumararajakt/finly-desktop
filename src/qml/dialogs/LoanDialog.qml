import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property string loanType: "lent"

    title: qsTr("New Loan Record")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 460

    onOpened: {
        loanType = "lent"
        contactField.text = ""
        amountField.text = ""
        accountCombo.model = Accounts.accountNames()
        accountCombo.currentIndex = 0
        startDateField.selectedDate = Qt.formatDate(new Date(), "yyyy-MM-dd")
        dueDateField.selectedDate = ""
        notesField.text = ""
        contactField.forceActiveFocus()
    }

    onAccepted: {
        var contact = contactField.text.trim()
        var amt = parseFloat(amountField.text) || 0.0
        if (contact.length === 0 || amt <= 0) return
        Loans.addLoan(
            contact,
            loanType,
            amt,
            accountCombo.currentText,
            startDateField.selectedDate.trim(),
            dueDateField.selectedDate.trim(),
            notesField.text.trim()
        )
    }

    bodyContent: [
        RowLayout {
            Layout.fillWidth: true
            spacing: FinlyTheme.smallSpacing

            Button {
                Layout.fillWidth: true
                text: qsTr("I Lent Money")
                checkable: true
                checked: dialog.loanType === "lent"
                onClicked: dialog.loanType = "lent"
            }
            Button {
                Layout.fillWidth: true
                text: qsTr("I Borrowed Money")
                checkable: true
                checked: dialog.loanType === "borrowed"
                onClicked: dialog.loanType = "borrowed"
            }
        },

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Contact Name:") }
            TextField {
                id: contactField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Alex, Bob, Sarah")
            }

            Label { text: qsTr("Amount (%1):").arg(SettingsMgr.currencySymbol) }
            TextField {
                id: amountField
                Layout.fillWidth: true
                placeholderText: "0.00"
                validator: DoubleValidator { bottom: 0.01 }
            }

            Label { text: qsTr("Account:") }
            AppComboBox {
                id: accountCombo
                Layout.fillWidth: true
            }

            Label { text: qsTr("Start Date:") }
            AppDatePicker {
                id: startDateField
                Layout.fillWidth: true
                placeholderText: qsTr("Select start date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            Label { text: qsTr("Due Date (Optional):") }
            AppDatePicker {
                id: dueDateField
                Layout.fillWidth: true
                placeholderText: qsTr("Select due date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            Label { text: qsTr("Notes:") }
            TextField {
                id: notesField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Concert tickets, trip split")
            }
        }
    ]
}
