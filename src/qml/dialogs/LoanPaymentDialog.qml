import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var targetLoan: null

    title: qsTr("Record Loan Payment")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 440

    onOpened: {
        var accNames = Accounts.accountNames()
        accountCombo.model = accNames
        if (targetLoan) {
            var idx = accNames.indexOf(targetLoan.account)
            accountCombo.currentIndex = idx >= 0 ? idx : 0
            amountField.text = String(targetLoan.remainingAmount)
        } else {
            amountField.text = ""
        }
        dateField.selectedDate = Qt.formatDate(new Date(), "yyyy-MM-dd")
        notesField.text = ""
        amountField.forceActiveFocus()
    }

    onAccepted: {
        if (!targetLoan) return
        var amt = parseFloat(amountField.text) || 0.0
        if (amt <= 0) return
        Loans.recordPayment(
            targetLoan.id,
            amt,
            accountCombo.currentText,
            dateField.selectedDate.trim(),
            notesField.text.trim()
        )
    }

    bodyContent: [
        AppCard {
            visible: dialog.targetLoan !== null
            Layout.fillWidth: true
            contentItem: RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: dialog.targetLoan
                        ? qsTr("%1 · Remaining: %2").arg(dialog.targetLoan.contactName).arg(root.formatMoney(dialog.targetLoan.remainingAmount))
                        : ""
                    font.bold: true
                }
                ToolButton {
                    text: qsTr("Full")
                    onClicked: if (dialog.targetLoan) amountField.text = String(dialog.targetLoan.remainingAmount)
                }
                ToolButton {
                    text: qsTr("50%")
                    onClicked: if (dialog.targetLoan) amountField.text = (dialog.targetLoan.remainingAmount / 2.0).toFixed(2)
                }
            }
        },

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Payment Amount (%1):").arg(SettingsMgr.currencySymbol) }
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

            Label { text: qsTr("Date:") }
            AppDatePicker {
                id: dateField
                Layout.fillWidth: true
                placeholderText: qsTr("Select date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            Label { text: qsTr("Notes:") }
            TextField {
                id: notesField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Bank transfer, cash returned")
            }
        }
    ]
}
