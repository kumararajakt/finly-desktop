import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppPage {
    id: page

    title: qsTr("Transactions")

    property bool showFilters: false
    property var selectedIds: []
    property string sortField: "date"
    property bool sortAscending: false

    signal openAddTransaction()
    signal openEditTransaction(var txData)
    signal openImportCSV()
    signal exportCSV()
    signal openAskFinly(string prompt)

    pageActions: [
        Action {
            text: TransactionFilter.activeFiltersCount > 0
                ? qsTr("Filters (%1)").arg(TransactionFilter.activeFiltersCount)
                : qsTr("Filters")
            icon.source: FinlyTheme.icon("view-filter")
            checkable: true
            checked: page.showFilters
            onTriggered: page.showFilters = !page.showFilters
        },
        Action {
            text: qsTr("Import CSV")
            icon.source: FinlyTheme.icon("document-import")
            onTriggered: page.openImportCSV()
        },
        Action {
            text: qsTr("Export CSV")
            icon.source: FinlyTheme.icon("document-export")
            enabled: TransactionFilter.filteredCount > 0
            onTriggered: page.exportCSV()
        },
        Action {
            text: qsTr("New Transaction")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddTransaction()
        }
    ]

    function toggleSort(field) {
        if (page.sortField === field) {
            page.sortAscending = !page.sortAscending
        } else {
            page.sortField = field
            page.sortAscending = (field !== "date")
        }
        TransactionFilter.sortByField(page.sortField, page.sortAscending)
    }

    function isSelected(txId) {
        return page.selectedIds.indexOf(txId) !== -1
    }

    function toggleRowSelection(txId) {
        var copy = page.selectedIds.slice()
        var idx = copy.indexOf(txId)
        if (idx === -1) {
            copy.push(txId)
        } else {
            copy.splice(idx, 1)
        }
        page.selectedIds = copy
    }

    // Search & Segmented Filter Tabs
    GridLayout {
        Layout.fillWidth: true
        columns: root.isWidescreen ? 2 : 1
        columnSpacing: FinlyTheme.smallSpacing
        rowSpacing: FinlyTheme.smallSpacing

        AppSearchField {
            Layout.fillWidth: true
            placeholderText: qsTr("Search transactions...")
            text: TransactionFilter.searchQuery
            onTextChanged: TransactionFilter.searchQuery = text
        }

        Flow {
            Layout.fillWidth: !root.isWidescreen
            spacing: FinlyTheme.smallSpacing

            Repeater {
                model: [
                    { id: "all", label: qsTr("All") },
                    { id: "expense", label: qsTr("Expenses") },
                    { id: "income", label: qsTr("Income") },
                    { id: "transfer", label: qsTr("Transfers") },
                    { id: "pending", label: qsTr("Pending") },
                    { id: "flagged", label: qsTr("Flagged") }
                ]

                delegate: Button {
                    required property var modelData
                    text: modelData.label
                    checkable: true
                    checked: TransactionFilter.activeFilter === modelData.id
                    onClicked: {
                        root.activeFilter = modelData.id
                        TransactionFilter.activeFilter = modelData.id
                    }
                }
            }
        }
    }

    // Collapsible Advanced Filters Panel
    AppCard {
        visible: page.showFilters
        Layout.fillWidth: true

        contentItem: ColumnLayout {
            spacing: FinlyTheme.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Advanced Filters")
                    font.bold: true
                }
                ToolButton {
                    visible: TransactionFilter.activeFiltersCount > 0
                    text: qsTr("Reset all filters")
                    onClicked: TransactionFilter.clearAllFilters()
                }
                ToolButton {
                    icon.source: FinlyTheme.icon("window-close")
                    onClicked: page.showFilters = false
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.isWidescreen ? 4 : (page.width > 480 ? 2 : 1)
                columnSpacing: FinlyTheme.mediumSpacing
                rowSpacing: FinlyTheme.smallSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Account"); font.pixelSize: 11; opacity: 0.7 }
                    AppComboBox {
                        Layout.fillWidth: true
                        emptyItemText: qsTr("All Accounts")
                        model: [""].concat(Accounts.accountNames())
                        currentIndex: Math.max(0, model.indexOf(TransactionFilter.filterAccount))
                        onActivated: TransactionFilter.filterAccount = currentText
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Category"); font.pixelSize: 11; opacity: 0.7 }
                    AppComboBox {
                        Layout.fillWidth: true
                        emptyItemText: qsTr("All Categories")
                        model: [""].concat(Categories.categoryNames())
                        currentIndex: Math.max(0, model.indexOf(TransactionFilter.filterCategory))
                        onActivated: TransactionFilter.filterCategory = currentText
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Date Range"); font.pixelSize: 11; opacity: 0.7 }
                    AppComboBox {
                        Layout.fillWidth: true
                        textRole: "label"
                        valueRole: "id"
                        model: [
                            { id: "all", label: qsTr("All Time") },
                            { id: "this_month", label: qsTr("This Month") },
                            { id: "last_month", label: qsTr("Last Month") },
                            { id: "last_30_days", label: qsTr("Last 30 Days") },
                            { id: "this_year", label: qsTr("This Year") },
                            { id: "custom", label: qsTr("Custom Range") }
                        ]
                        currentIndex: Math.max(0, indexOfValue(TransactionFilter.datePreset))
                        onActivated: TransactionFilter.datePreset = currentValue
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Amount Range"); font.pixelSize: 11; opacity: 0.7 }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: qsTr("Min")
                            validator: DoubleValidator {}
                            text: TransactionFilter.minAmount
                            onTextChanged: TransactionFilter.minAmount = text
                        }
                        TextField {
                            Layout.fillWidth: true
                            placeholderText: qsTr("Max")
                            validator: DoubleValidator {}
                            text: TransactionFilter.maxAmount
                            onTextChanged: TransactionFilter.maxAmount = text
                        }
                    }
                }
            }

            // Custom Date Inputs
            RowLayout {
                visible: TransactionFilter.datePreset === "custom"
                Layout.fillWidth: true
                spacing: FinlyTheme.mediumSpacing

                Label { text: qsTr("Start Date:"); font.pixelSize: 11; opacity: 0.8 }
                AppDatePicker {
                    Layout.preferredWidth: 175
                    placeholderText: qsTr("Start date")
                    selectedDate: TransactionFilter.customStartDate
                    onDateSelected: (isoDate) => TransactionFilter.customStartDate = isoDate
                }
                Label { text: qsTr("End Date:"); font.pixelSize: 11; opacity: 0.8 }
                AppDatePicker {
                    Layout.preferredWidth: 175
                    placeholderText: qsTr("End date")
                    selectedDate: TransactionFilter.customEndDate
                    onDateSelected: (isoDate) => TransactionFilter.customEndDate = isoDate
                }
                Item { Layout.fillWidth: true }
            }
        }
    }

    // Multi-Select Bar
    AppInlineMessage {
        visible: page.selectedIds.length > 0
        Layout.fillWidth: true
        type: AppInlineMessage.Information
        text: qsTr("%1 transaction(s) selected").arg(page.selectedIds.length)
        actions: [
            Action {
                enabled: SettingsMgr.aiEnabled
                text: qsTr("Ask Finly about %1 selected").arg(page.selectedIds.length)
                icon.source: FinlyTheme.icon("quickopen")
                onTriggered: page.openAskFinly(qsTr("Review my %1 selected transactions.").arg(page.selectedIds.length))
            },
            Action {
                text: qsTr("Clear")
                icon.source: FinlyTheme.icon("edit-clear")
                onTriggered: page.selectedIds = []
            }
        ]
    }

    // Empty State
    AppPlaceholder {
        visible: TransactionFilter.filteredCount === 0
        Layout.fillWidth: true
        Layout.topMargin: FinlyTheme.gridUnit * 3
        iconName: "view-list-details"
        text: Transactions.count === 0 ? qsTr("No transactions yet") : qsTr("No matching transactions")
        explanation: Transactions.count === 0
            ? qsTr("Add a transaction manually or import a CSV bank statement.")
            : qsTr("Try adjusting your search or filter criteria.")
        helpfulAction: Action {
            text: qsTr("Add Transaction")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddTransaction()
        }
    }

    // Table Card
    AppCard {
        id: tableCard
        visible: TransactionFilter.filteredCount > 0
        Layout.fillWidth: true

        readonly property int colCheckW: 32
        readonly property int colDateW: 96
        readonly property int colCatW: 140
        readonly property int colAccW: 150
        readonly property int colAmtW: 130
        readonly property int colStatusW: 90
        readonly property int colActionsW: SettingsMgr.aiEnabled ? 132 : 98

        contentItem: ColumnLayout {
            spacing: 0

            RowLayout {
                visible: root.isWidescreen
                Layout.fillWidth: true
                spacing: FinlyTheme.smallSpacing

                CheckBox {
                    Layout.preferredWidth: tableCard.colCheckW
                    Layout.minimumWidth: tableCard.colCheckW
                    Layout.maximumWidth: tableCard.colCheckW
                    checked: page.selectedIds.length > 0 && page.selectedIds.length === TransactionFilter.filteredCount
                    onToggled: {
                        if (checked) {
                            var all = []
                            for (var i = 0; i < TransactionFilter.filteredCount; ++i) {
                                all.push(TransactionFilter.data(TransactionFilter.index(i, 0), Qt.UserRole + 1))
                            }
                            page.selectedIds = all
                        } else {
                            page.selectedIds = []
                        }
                    }
                }
                ToolButton {
                    text: qsTr("Date") + (page.sortField === "date" ? (page.sortAscending ? " ↑" : " ↓") : "")
                    font.bold: true
                    Layout.preferredWidth: tableCard.colDateW
                    Layout.minimumWidth: tableCard.colDateW
                    Layout.maximumWidth: tableCard.colDateW
                    onClicked: page.toggleSort("date")
                }
                ToolButton {
                    text: qsTr("Payee") + (page.sortField === "payee" ? (page.sortAscending ? " ↑" : " ↓") : "")
                    font.bold: true
                    Layout.fillWidth: true
                    Layout.minimumWidth: 140
                    Layout.preferredWidth: 100
                    onClicked: page.toggleSort("payee")
                }
                ToolButton {
                    text: qsTr("Category") + (page.sortField === "category" ? (page.sortAscending ? " ↑" : " ↓") : "")
                    font.bold: true
                    Layout.preferredWidth: tableCard.colCatW
                    Layout.minimumWidth: tableCard.colCatW
                    Layout.maximumWidth: tableCard.colCatW
                    onClicked: page.toggleSort("category")
                }
                Label {
                    text: qsTr("Account")
                    font.bold: true
                    Layout.preferredWidth: tableCard.colAccW
                    Layout.minimumWidth: tableCard.colAccW
                    Layout.maximumWidth: tableCard.colAccW
                }
                ToolButton {
                    text: qsTr("Amount") + (page.sortField === "amount" ? (page.sortAscending ? " ↑" : " ↓") : "")
                    font.bold: true
                    Layout.preferredWidth: tableCard.colAmtW
                    Layout.minimumWidth: tableCard.colAmtW
                    Layout.maximumWidth: tableCard.colAmtW
                    onClicked: page.toggleSort("amount")
                }
                ToolButton {
                    text: qsTr("Status") + (page.sortField === "status" ? (page.sortAscending ? " ↑" : " ↓") : "")
                    font.bold: true
                    Layout.preferredWidth: tableCard.colStatusW
                    Layout.minimumWidth: tableCard.colStatusW
                    Layout.maximumWidth: tableCard.colStatusW
                    onClicked: page.toggleSort("status")
                }
                Item {
                    Layout.preferredWidth: tableCard.colActionsW
                    Layout.minimumWidth: tableCard.colActionsW
                    Layout.maximumWidth: tableCard.colActionsW
                }
            }

            AppSeparator {
                visible: root.isWidescreen
            }

            Repeater {
                model: TransactionFilter

                delegate: ColumnLayout {
                    id: txRow
                    required property string txId
                    required property string date
                    required property string payee
                    required property string category
                    required property string categoryColor
                    required property string account
                    required property string toAccount
                    required property double amount
                    required property string txType
                    required property string status
                    required property string notes

                    Layout.fillWidth: true
                    spacing: 0

                    // Desktop Table Row
                    RowLayout {
                        visible: root.isWidescreen
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        spacing: FinlyTheme.smallSpacing

                        CheckBox {
                            Layout.preferredWidth: tableCard.colCheckW
                            Layout.minimumWidth: tableCard.colCheckW
                            Layout.maximumWidth: tableCard.colCheckW
                            checked: page.isSelected(txRow.txId)
                            onToggled: page.toggleRowSelection(txRow.txId)
                        }

                        Label {
                            text: txRow.date
                            font.pixelSize: 12
                            Layout.preferredWidth: tableCard.colDateW
                            Layout.minimumWidth: tableCard.colDateW
                            Layout.maximumWidth: tableCard.colDateW
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 140
                            Layout.preferredWidth: 100
                            spacing: 0
                            Label {
                                Layout.fillWidth: true
                                text: txRow.payee
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                visible: txRow.notes.length > 0
                                Layout.fillWidth: true
                                text: txRow.notes
                                font.pixelSize: 10
                                opacity: 0.65
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            Layout.preferredWidth: tableCard.colCatW
                            Layout.minimumWidth: tableCard.colCatW
                            Layout.maximumWidth: tableCard.colCatW
                            spacing: 6
                            Rectangle {
                                width: 8
                                height: 8
                                radius: 4
                                color: txRow.categoryColor || FinlyTheme.highlightColor
                            }
                            Label {
                                Layout.fillWidth: true
                                text: txRow.category
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                        }

                        Label {
                            Layout.preferredWidth: tableCard.colAccW
                            Layout.minimumWidth: tableCard.colAccW
                            Layout.maximumWidth: tableCard.colAccW
                            text: txRow.txType === "transfer" && txRow.toAccount.length > 0
                                ? txRow.account + " → " + txRow.toAccount
                                : txRow.account
                            font.pixelSize: 12
                            opacity: 0.8
                            elide: Text.ElideRight
                        }

                        Label {
                            Layout.preferredWidth: tableCard.colAmtW
                            Layout.minimumWidth: tableCard.colAmtW
                            Layout.maximumWidth: tableCard.colAmtW
                            horizontalAlignment: Text.AlignRight
                            rightPadding: 8
                            text: (txRow.amount > 0 && txRow.txType !== "transfer" ? "+" : "") + root.formatMoney(txRow.amount)
                            font.bold: true
                            elide: Text.ElideRight
                            color: txRow.txType === "transfer"
                                ? FinlyTheme.textColor
                                : (txRow.amount >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor)
                        }

                        Label {
                            Layout.preferredWidth: tableCard.colStatusW
                            Layout.minimumWidth: tableCard.colStatusW
                            Layout.maximumWidth: tableCard.colStatusW
                            horizontalAlignment: Text.AlignHCenter
                            text: txRow.status.toUpperCase()
                            font.pixelSize: 10
                            font.bold: true
                            color: txRow.status === "flagged"
                                ? FinlyTheme.neutralTextColor
                                : (txRow.status === "pending" ? FinlyTheme.disabledTextColor : FinlyTheme.positiveTextColor)
                        }

                        RowLayout {
                            Layout.preferredWidth: tableCard.colActionsW
                            Layout.minimumWidth: tableCard.colActionsW
                            Layout.maximumWidth: tableCard.colActionsW
                            spacing: 2

                            ToolButton {
                                visible: SettingsMgr.aiEnabled
                                icon.source: FinlyTheme.icon("quickopen")
                                ToolTip.visible: hovered
                                ToolTip.text: qsTr("Review with Finly AI")
                                onClicked: page.openAskFinly(qsTr("Review transaction at %1 for %2").arg(txRow.payee).arg(root.formatMoney(Math.abs(txRow.amount))))
                            }

                            ToolButton {
                                icon.source: FinlyTheme.icon("document-edit")
                                ToolTip.visible: hovered
                                ToolTip.text: qsTr("Edit Transaction")
                                onClicked: page.openEditTransaction({
                                    id: txRow.txId,
                                    date: txRow.date,
                                    payee: txRow.payee,
                                    category: txRow.category,
                                    categoryColor: txRow.categoryColor,
                                    account: txRow.account,
                                    toAccount: txRow.toAccount,
                                    amount: txRow.amount,
                                    type: txRow.txType,
                                    status: txRow.status,
                                    notes: txRow.notes
                                })
                            }

                            ToolButton {
                                icon.source: FinlyTheme.icon("flag")
                                ToolTip.visible: hovered
                                ToolTip.text: txRow.status === "flagged" ? qsTr("Unflag") : qsTr("Flag")
                                onClicked: Transactions.toggleFlagTransaction(txRow.txId)
                            }

                            ToolButton {
                                icon.source: FinlyTheme.icon("edit-delete")
                                ToolTip.visible: hovered
                                ToolTip.text: qsTr("Delete Transaction")
                                onClicked: Transactions.deleteTransaction(txRow.txId)
                            }
                        }
                    }

                    // Mobile / Narrow Compact Row
                    ColumnLayout {
                        visible: !root.isWidescreen
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        Layout.bottomMargin: 8
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: FinlyTheme.smallSpacing

                            CheckBox {
                                checked: page.isSelected(txRow.txId)
                                onToggled: page.toggleRowSelection(txRow.txId)
                            }
                            Label {
                                Layout.fillWidth: true
                                text: txRow.payee
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                text: (txRow.amount > 0 && txRow.txType !== "transfer" ? "+" : "") + root.formatMoney(txRow.amount)
                                font.bold: true
                                color: txRow.txType === "transfer"
                                    ? FinlyTheme.textColor
                                    : (txRow.amount >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 32
                            spacing: FinlyTheme.smallSpacing

                            Label {
                                text: txRow.date + " · " + txRow.category + " · " + txRow.account
                                font.pixelSize: 11
                                opacity: 0.75
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            ToolButton {
                                icon.source: FinlyTheme.icon("document-edit")
                                onClicked: page.openEditTransaction({
                                    id: txRow.txId,
                                    date: txRow.date,
                                    payee: txRow.payee,
                                    category: txRow.category,
                                    categoryColor: txRow.categoryColor,
                                    account: txRow.account,
                                    toAccount: txRow.toAccount,
                                    amount: txRow.amount,
                                    type: txRow.txType,
                                    status: txRow.status,
                                    notes: txRow.notes
                                })
                            }
                            ToolButton {
                                icon.source: FinlyTheme.icon("flag")
                                onClicked: Transactions.toggleFlagTransaction(txRow.txId)
                            }
                            ToolButton {
                                icon.source: FinlyTheme.icon("edit-delete")
                                onClicked: Transactions.deleteTransaction(txRow.txId)
                            }
                        }
                    }

                    AppSeparator {
                        visible: root.isWidescreen
                    }
                }
            }
        }
    }
}
