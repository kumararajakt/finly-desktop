import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.Dialog {
    id: dialog

    property string loanType: "lent" // "lent" | "borrowed"

    title: i18n("New Loan Record")
    standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
    preferredWidth: 460
    padding: Kirigami.Units.largeSpacing

    onOpened: {
        loanType = "lent";
        contactField.text = "";
        amountField.text = "";
        accountCombo.model = Accounts.accountNames();
        accountCombo.currentIndex = 0;
        startDateField.selectedDate = Qt.formatDate(new Date(), "yyyy-MM-dd");
        dueDateField.selectedDate = "";
        notesField.text = "";
        contactField.forceActiveFocus();
    }

    onAccepted: {
        var contact = contactField.text.trim();
        var amt = parseFloat(amountField.text) || 0.0;
        if (contact.length === 0 || amt <= 0) return;
        Loans.addLoan(
            contact,
            loanType,
            amt,
            accountCombo.currentText,
            startDateField.selectedDate.trim(),
            dueDateField.selectedDate.trim(),
            notesField.text.trim()
        );
    }

    ColumnLayout {
        spacing: Kirigami.Units.mediumSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Controls.Button {
                Layout.fillWidth: true
                text: i18n("I Lent Money")
                checkable: true
                checked: dialog.loanType === "lent"
                onClicked: dialog.loanType = "lent"
            }
            Controls.Button {
                Layout.fillWidth: true
                text: i18n("I Borrowed Money")
                checkable: true
                checked: dialog.loanType === "borrowed"
                onClicked: dialog.loanType = "borrowed"
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            wideMode: root.isWidescreen

            Controls.TextField {
                id: contactField
                Kirigami.FormData.label: i18n("Contact Name:")
                Layout.fillWidth: true
                placeholderText: i18n("e.g. Alex, Bob, Sarah")
            }

            Controls.TextField {
                id: amountField
                Kirigami.FormData.label: i18n("Amount (%1):", SettingsMgr.currencySymbol)
                Layout.fillWidth: true
                placeholderText: "0.00"
                validator: DoubleValidator { bottom: 0.01 }
            }

            FinlyComboBox {
                id: accountCombo
                Kirigami.FormData.label: i18n("Account:")
                Layout.fillWidth: true
            }

            FinlyDatePicker {
                id: startDateField
                Kirigami.FormData.label: i18n("Start Date:")
                Layout.fillWidth: true
                placeholderText: i18n("Select start date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            FinlyDatePicker {
                id: dueDateField
                Kirigami.FormData.label: i18n("Due Date (Optional):")
                Layout.fillWidth: true
                placeholderText: i18n("Select due date")
                onDateSelected: (isoDate) => selectedDate = isoDate
            }

            Controls.TextField {
                id: notesField
                Kirigami.FormData.label: i18n("Notes:")
                Layout.fillWidth: true
                placeholderText: i18n("e.g. Concert tickets, trip split")
            }
        }
    }
}
