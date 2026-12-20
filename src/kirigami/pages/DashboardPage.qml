import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: page

    title: i18n("Dashboard")

    signal navigateToTransactions(string filterId)
    signal openAddTransaction()
    signal openAddAccount()
    signal openAskFinly(string prompt)
    signal requestEditAccount(var accountData)
    signal requestDeleteAccount(string accountId, string accountName)

    actions: [
        Kirigami.Action {
            text: i18n("Add Account")
            icon.name: "list-add"
            onTriggered: page.openAddAccount()
        },
        Kirigami.Action {
            text: i18n("New Transaction")
            icon.name: "document-new"
            onTriggered: page.openAddTransaction()
        }
    ]

    property bool digestCollapsed: false
    property string digestText: ""

    function navigateWithDashboardDate(filterId) {
        TransactionFilter.datePreset = Transactions.dashboardDatePreset;
        TransactionFilter.customStartDate = Transactions.dashboardStartDate;
        TransactionFilter.customEndDate = Transactions.dashboardEndDate;
        page.navigateToTransactions(filterId);
    }

    Connections {
        target: AiSvc
        function onDigestGenerated(summary, error) {
            if (error && error.length > 0) {
                page.digestText = i18n("Error generating digest: %1", error);
            } else {
                page.digestText = summary;
            }
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: Kirigami.Units.largeSpacing

        // Date Filter Bar (right-aligned)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Controls.Label {
                    text: i18n("%1 transactions", Transactions.dashboardFilteredCount)
                    font.pixelSize: 12
                    opacity: 0.7
                }

                Item { Layout.fillWidth: true }

                Controls.ToolButton {
                    visible: Transactions.dashboardDatePreset !== "this_month"
                    text: i18n("Reset")
                    icon.name: "edit-clear"
                    onClicked: Transactions.resetDashboardDateFilter()
                }

                Kirigami.Icon {
                    source: "view-calendar"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                }

                Controls.Label {
                    text: i18n("Date Range:")
                    font.bold: true
                }

                FinlyComboBox {
                    id: dashboardDateCombo
                    Layout.preferredWidth: 180
                    textRole: "label"
                    valueRole: "id"
                    model: [
                        { id: "this_month", label: i18n("This Month") },
                        { id: "last_month", label: i18n("Last Month") },
                        { id: "last_30_days", label: i18n("Last 30 Days") },
                        { id: "this_year", label: i18n("This Year") },
                        { id: "all", label: i18n("All Time") },
                        { id: "custom", label: i18n("Custom Range") }
                    ]
                    currentIndex: Math.max(0, indexOfValue(Transactions.dashboardDatePreset))
                    onActivated: Transactions.dashboardDatePreset = currentValue
                }
            }

            RowLayout {
                visible: Transactions.dashboardDatePreset === "custom"
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                Item { Layout.fillWidth: true }

                Controls.Label { text: i18n("From:"); font.pixelSize: 11; opacity: 0.8 }
                FinlyDatePicker {
                    Layout.preferredWidth: 175
                    placeholderText: i18n("Start date")
                    selectedDate: Transactions.dashboardStartDate
                    onDateSelected: (isoDate) => Transactions.dashboardStartDate = isoDate
                }

                Controls.Label { text: i18n("To:"); font.pixelSize: 11; opacity: 0.8 }
                FinlyDatePicker {
                    Layout.preferredWidth: 175
                    placeholderText: i18n("End date")
                    selectedDate: Transactions.dashboardEndDate
                    onDateSelected: (isoDate) => Transactions.dashboardEndDate = isoDate
                }
            }
        }

        // Top KPI Row
        GridLayout {
            Layout.fillWidth: true
            columns: root.isWidescreen ? 4 : 1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing

            // Net Worth Card
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Controls.Label {
                        text: i18n("TOTAL NET WORTH")
                        font.pixelSize: 10
                        font.bold: true
                        opacity: 0.6
                    }
                    Controls.Label {
                        text: root.formatMoney(Accounts.totalNetWorth)
                        font.pixelSize: 22
                        font.bold: true
                        color: Accounts.totalNetWorth < 0 ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                    }
                    RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Controls.Label {
                            text: i18n("Assets: %1", root.formatMoney(Accounts.totalAssets))
                            font.pixelSize: 11
                            color: Kirigami.Theme.positiveTextColor
                        }
                        Controls.Label {
                            text: i18n("Debt: %1", root.formatMoney(Accounts.totalLiabilities))
                            font.pixelSize: 11
                            color: Kirigami.Theme.negativeTextColor
                        }
                    }
                }
            }

            // Inflow Card
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Controls.Label {
                        text: i18n("TOTAL INFLOW")
                        font.pixelSize: 10
                        font.bold: true
                        opacity: 0.6
                    }
                    Controls.Label {
                        text: root.formatMoney(Transactions.dashboardInflow)
                        font.pixelSize: 22
                        font.bold: true
                        color: Kirigami.Theme.positiveTextColor
                    }
                    Controls.Label {
                        text: i18n("Excludes transfers")
                        font.pixelSize: 11
                        opacity: 0.6
                    }
                }
            }

            // Outflow Card
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Controls.Label {
                        text: i18n("TOTAL OUTFLOW")
                        font.pixelSize: 10
                        font.bold: true
                        opacity: 0.6
                    }
                    Controls.Label {
                        text: root.formatMoney(Transactions.dashboardOutflow)
                        font.pixelSize: 22
                        font.bold: true
                        color: Kirigami.Theme.negativeTextColor
                    }
                    Controls.Label {
                        text: i18n("Savings Rate: %1%", Transactions.dashboardSavingsRate.toFixed(1))
                        font.pixelSize: 11
                        opacity: 0.75
                    }
                }
            }

            // Attention / Status Card
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing
                    Controls.Label {
                        text: i18n("NEEDS ATTENTION")
                        font.pixelSize: 10
                        font.bold: true
                        opacity: 0.6
                    }
                    RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Controls.ToolButton {
                            text: i18n("%1 Pending", Transactions.dashboardPendingCount)
                            icon.name: "chronometer"
                            onClicked: page.navigateWithDashboardDate("pending")
                        }
                        Controls.ToolButton {
                            text: i18n("%1 Flagged", Transactions.dashboardFlaggedCount)
                            icon.name: "flag"
                            onClicked: page.navigateWithDashboardDate("flagged")
                        }
                    }
                    Controls.Label {
                        text: i18n("Net Cash Flow: %1", root.formatMoney(Transactions.dashboardNetCashFlow))
                        font.pixelSize: 11
                        color: Transactions.dashboardNetCashFlow >= 0 ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.negativeTextColor
                    }
                }
            }
        }

        // Conditional AI Financial Health Digest
        Kirigami.AbstractCard {
            visible: SettingsMgr.aiEnabled
            Layout.fillWidth: true

            contentItem: ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "quickopen"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    }

                    Controls.Label {
                        Layout.fillWidth: true
                        text: i18n("AI Financial Health Digest")
                        font.bold: true
                        font.pixelSize: 14
                    }

                    Controls.ToolButton {
                        text: AiSvc.busy ? i18n("Generating...") : i18n("Refresh")
                        icon.name: "view-refresh"
                        enabled: !AiSvc.busy
                        onClicked: AiSvc.generateHealthDigest()
                    }

                    Controls.ToolButton {
                        text: i18n("Ask Finly")
                        icon.name: "document-edit"
                        onClicked: page.openAskFinly(i18n("Provide a full breakdown of my financial health digest."))
                    }

                    Controls.ToolButton {
                        icon.name: page.digestCollapsed ? "arrow-down" : "arrow-up"
                        onClicked: page.digestCollapsed = !page.digestCollapsed
                    }
                }

                Controls.Label {
                    visible: !page.digestCollapsed
                    Layout.fillWidth: true
                    text: page.digestText.length > 0
                        ? page.digestText
                        : i18n("Click Refresh to generate an AI summary of your spending trends, budgets, and savings rate.")
                    wrapMode: Text.WordWrap
                    opacity: page.digestText.length > 0 ? 0.95 : 0.75
                }
            }
        }

        // Two-column section: Category Breakdown & Accounts
        GridLayout {
            Layout.fillWidth: true
            columns: page.width > 900 ? 2 : 1
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing

            // Category Breakdown
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                Layout.fillHeight: true

                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.mediumSpacing

                    Controls.Label {
                        text: i18n("Expense Breakdown by Category")
                        font.bold: true
                        font.pixelSize: 14
                    }

                    Controls.Label {
                        visible: Transactions.dashboardCategoryBreakdown.length === 0
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: Transactions.dashboardDatePreset === "all"
                            ? i18n("No expenses recorded yet.")
                            : i18n("No expenses in the selected date range.")
                        opacity: 0.6
                    }

                    Repeater {
                        model: Transactions.dashboardCategoryBreakdown

                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: modelData.color || Kirigami.Theme.highlightColor
                                }
                                Controls.Label {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    font.bold: true
                                }
                                Controls.Label {
                                    text: root.formatMoney(modelData.amount) + " (" + modelData.percentage + "%)"
                                    font.pixelSize: 12
                                    opacity: 0.8
                                }
                            }

                            Controls.ProgressBar {
                                Layout.fillWidth: true
                                from: 0
                                to: 100
                                value: modelData.percentage
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            // Accounts Summary
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                Layout.fillHeight: true

                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.mediumSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        Controls.Label {
                            Layout.fillWidth: true
                            text: i18n("Accounts")
                            font.bold: true
                            font.pixelSize: 14
                        }
                        Controls.ToolButton {
                            text: i18n("+ Add")
                            onClicked: page.openAddAccount()
                        }
                    }

                    Controls.Label {
                        visible: Accounts.count === 0
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: i18n("No accounts added yet.")
                        opacity: 0.6
                    }

                    Repeater {
                        model: Accounts

                        delegate: Controls.ItemDelegate {
                            id: dashAccDelegate
                            required property string accountId
                            required property string name
                            required property string accountType
                            required property double balance

                            Layout.fillWidth: true
                            onClicked: page.navigateToTransactions("account:" + name)

                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: dashAccContextMenu.popup()
                            }

                            Controls.Menu {
                                id: dashAccContextMenu

                                Controls.MenuItem {
                                    text: i18n("Edit Account")
                                    icon.name: "document-edit"
                                    onTriggered: page.requestEditAccount({
                                        accountId: dashAccDelegate.accountId,
                                        name: dashAccDelegate.name,
                                        accountType: dashAccDelegate.accountType,
                                        balance: dashAccDelegate.balance
                                    })
                                }

                                Controls.MenuItem {
                                    text: i18n("Delete Account")
                                    icon.name: "edit-delete"
                                    onTriggered: page.requestDeleteAccount(dashAccDelegate.accountId, dashAccDelegate.name)
                                }
                            }

                            contentItem: RowLayout {
                                spacing: Kirigami.Units.smallSpacing
                                Kirigami.Icon {
                                    source: {
                                        switch (accountType) {
                                        case "credit": return "view-financial-account-liability";
                                        case "savings": return "view-financial-account-savings";
                                        case "investment": return "view-financial-account-investment";
                                        case "loan": return "view-financial-account-loan";
                                        default: return "view-bank";
                                        }
                                    }
                                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                }
                                Controls.Label {
                                    Layout.fillWidth: true
                                    text: name
                                }
                                Controls.Label {
                                    text: root.formatMoney(balance)
                                    font.bold: true
                                    color: balance < 0 ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Recent Transactions
        Kirigami.AbstractCard {
            Layout.fillWidth: true

            contentItem: ColumnLayout {
                spacing: Kirigami.Units.mediumSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Controls.Label {
                        Layout.fillWidth: true
                        text: i18n("Recent Transactions")
                        font.bold: true
                        font.pixelSize: 14
                    }
                    Controls.ToolButton {
                        text: i18n("View All →")
                        onClicked: page.navigateWithDashboardDate("all")
                    }
                }

                Controls.Label {
                    visible: Transactions.dashboardRecentTransactions.length === 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: Transactions.dashboardDatePreset === "all"
                        ? i18n("No transactions yet. Click New Transaction to record your first entry.")
                        : i18n("No transactions in the selected date range.")
                    opacity: 0.6
                }

                Repeater {
                    model: Transactions.dashboardRecentTransactions

                    delegate: Controls.ItemDelegate {
                        required property var modelData

                        Layout.fillWidth: true
                        onClicked: page.navigateWithDashboardDate("all")

                        contentItem: RowLayout {
                            spacing: Kirigami.Units.mediumSpacing
                            Controls.Label {
                                text: modelData.date
                                font.pixelSize: 11
                                opacity: 0.65
                                Layout.preferredWidth: 85
                            }
                            Controls.Label {
                                Layout.fillWidth: true
                                text: modelData.payee
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Controls.Label {
                                text: modelData.category
                                font.pixelSize: 11
                                opacity: 0.75
                            }
                            Controls.Label {
                                text: modelData.account
                                font.pixelSize: 11
                                opacity: 0.65
                            }
                            Controls.Label {
                                text: (modelData.amount > 0 && modelData.txType !== "transfer" ? "+" : "") + root.formatMoney(modelData.amount)
                                font.bold: true
                                color: modelData.txType === "transfer"
                                    ? Kirigami.Theme.textColor
                                    : (modelData.amount >= 0 ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.negativeTextColor)
                            }
                        }
                    }
                }
            }
        }
    }
}
