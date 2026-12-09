import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppPage {
    id: page

    title: qsTr("Loans & Debts")

    property string searchQuery: ""
    property string activeFilter: "all"
    property string expandedLoanId: ""

    signal openAddLoan()
    signal openRecordPayment(var loanData)

    pageActions: [
        Action {
            text: qsTr("New Loan")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddLoan()
        }
    ]

    // KPI Summary
    GridLayout {
        Layout.fillWidth: true
        columns: Math.max(1, Math.min(3, Math.floor(page.width / 260)))
        columnSpacing: FinlyTheme.largeSpacing
        rowSpacing: FinlyTheme.largeSpacing

        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                Label { text: qsTr("MONEY LENT (ACTIVE)"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                Label { text: root.formatMoney(Loans.totalLentOutstanding); font.pixelSize: 20; font.bold: true; color: FinlyTheme.positiveTextColor }
            }
        }
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                Label { text: qsTr("MONEY BORROWED (ACTIVE)"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                Label { text: root.formatMoney(Loans.totalBorrowedOutstanding); font.pixelSize: 20; font.bold: true; color: FinlyTheme.negativeTextColor }
            }
        }
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                Label { text: qsTr("NET LOAN BALANCE"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                Label {
                    text: root.formatMoney(Loans.netBalance)
                    font.pixelSize: 20
                    font.bold: true
                    color: Loans.netBalance >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor
                }
            }
        }
    }

    // Search & Filter Tabs
    GridLayout {
        Layout.fillWidth: true
        columns: root.isWidescreen ? 2 : 1
        columnSpacing: FinlyTheme.smallSpacing
        rowSpacing: FinlyTheme.smallSpacing

        AppSearchField {
            Layout.fillWidth: true
            placeholderText: qsTr("Search by friend, notes...")
            onTextChanged: page.searchQuery = text.toLowerCase().trim()
        }

        Flow {
            Layout.fillWidth: !root.isWidescreen
            spacing: FinlyTheme.smallSpacing

            Repeater {
                model: [
                    { id: "all", label: qsTr("All") },
                    { id: "lent", label: qsTr("Money Lent") },
                    { id: "borrowed", label: qsTr("Money Borrowed") },
                    { id: "settled", label: qsTr("Settled (%1)").arg(Loans.settledCount) }
                ]

                delegate: Button {
                    required property var modelData
                    text: modelData.label
                    checkable: true
                    checked: page.activeFilter === modelData.id
                    onClicked: page.activeFilter = modelData.id
                }
            }
        }
    }

    AppPlaceholder {
        visible: Loans.count === 0
        Layout.fillWidth: true
        Layout.topMargin: FinlyTheme.gridUnit * 3
        iconName: "wallet-open"
        text: qsTr("No loan records")
        explanation: qsTr("Track money lent to friends or borrowed without cluttering your spending stats.")
        helpfulAction: Action {
            text: qsTr("Record a Loan")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddLoan()
        }
    }

    // Loan Cards
    Repeater {
        model: Loans

        delegate: AppCard {
            id: lCard
            required property string loanId
            required property string contactName
            required property string loanType
            required property double initialAmount
            required property double remainingAmount
            required property string account
            required property string startDate
            required property string dueDate
            required property string notes
            required property string status

            readonly property bool matchesTab: {
                if (page.activeFilter === "lent") return loanType === "lent" && status === "active"
                if (page.activeFilter === "borrowed") return loanType === "borrowed" && status === "active"
                if (page.activeFilter === "settled") return status === "settled"
                return true
            }
            readonly property bool matchesSearch: page.searchQuery === ""
                || contactName.toLowerCase().indexOf(page.searchQuery) !== -1
                || notes.toLowerCase().indexOf(page.searchQuery) !== -1
                || account.toLowerCase().indexOf(page.searchQuery) !== -1

            visible: matchesTab && matchesSearch
            Layout.fillWidth: true

            contentItem: ColumnLayout {
                spacing: FinlyTheme.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: FinlyTheme.mediumSpacing

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            spacing: FinlyTheme.smallSpacing
                            Label {
                                text: lCard.contactName
                                font.bold: true
                                font.pixelSize: 15
                            }
                            Label {
                                text: lCard.loanType === "lent" ? qsTr("LENT") : qsTr("BORROWED")
                                font.pixelSize: 10
                                font.bold: true
                                color: lCard.loanType === "lent" ? FinlyTheme.positiveTextColor : FinlyTheme.neutralTextColor
                            }
                            Label {
                                text: lCard.status.toUpperCase()
                                font.pixelSize: 10
                                font.bold: true
                                opacity: 0.7
                            }
                        }
                        Label {
                            text: qsTr("Account: %1 · Started: %2%3")
                                .arg(lCard.account)
                                .arg(lCard.startDate)
                                .arg(lCard.dueDate.length > 0 ? qsTr(" · Due: %1").arg(lCard.dueDate) : "")
                            font.pixelSize: 11
                            opacity: 0.7
                        }
                        Label {
                            visible: lCard.notes.length > 0
                            text: lCard.notes
                            font.pixelSize: 11
                            opacity: 0.75
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignRight
                        Label {
                            text: root.formatMoney(lCard.remainingAmount)
                            font.pixelSize: 16
                            font.bold: true
                            color: lCard.status === "settled" ? FinlyTheme.positiveTextColor : FinlyTheme.textColor
                        }
                        Label {
                            text: qsTr("of %1").arg(root.formatMoney(lCard.initialAmount))
                            font.pixelSize: 11
                            opacity: 0.65
                        }
                    }

                    Button {
                        visible: lCard.status === "active"
                        text: qsTr("Record Payment")
                        icon.source: FinlyTheme.icon("list-add")
                        highlighted: true
                        onClicked: page.openRecordPayment({
                            id: lCard.loanId,
                            contactName: lCard.contactName,
                            type: lCard.loanType,
                            remainingAmount: lCard.remainingAmount,
                            account: lCard.account
                        })
                    }

                    ToolButton {
                        icon.source: FinlyTheme.icon(page.expandedLoanId === lCard.loanId ? "arrow-up" : "arrow-down")
                        text: qsTr("History")
                        onClicked: page.expandedLoanId = (page.expandedLoanId === lCard.loanId ? "" : lCard.loanId)
                    }

                    ToolButton {
                        icon.source: FinlyTheme.icon("edit-delete")
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("Delete Loan Record")
                        onClicked: Loans.deleteLoan(lCard.loanId)
                    }
                }

                ProgressBar {
                    Layout.fillWidth: true
                    from: 0
                    to: lCard.initialAmount > 0 ? lCard.initialAmount : 1
                    value: lCard.initialAmount - lCard.remainingAmount
                }

                // Payment History
                ColumnLayout {
                    visible: page.expandedLoanId === lCard.loanId
                    Layout.fillWidth: true
                    spacing: 4

                    AppSeparator {}

                    Label {
                        text: qsTr("Payment History")
                        font.bold: true
                        font.pixelSize: 12
                    }

                    Label {
                        visible: Loans.paymentsForLoan(lCard.loanId).length === 0
                        text: qsTr("No payments recorded yet.")
                        font.pixelSize: 11
                        opacity: 0.65
                    }

                    Repeater {
                        model: page.expandedLoanId === lCard.loanId ? Loans.paymentsForLoan(lCard.loanId) : []

                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Label { text: modelData.date; font.pixelSize: 11; opacity: 0.7; Layout.preferredWidth: 90 }
                            Label { text: modelData.account; font.pixelSize: 11; opacity: 0.75; Layout.fillWidth: true }
                            Label { text: modelData.notes; font.pixelSize: 11; opacity: 0.65; Layout.fillWidth: true }
                            Label { text: root.formatMoney(modelData.amount); font.bold: true; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }
}
