import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppPage {
    id: page

    title: qsTr("Dashboard")

    signal navigateToTransactions(string filterId)
    signal openAddTransaction()
    signal openAddAccount()
    signal openAskFinly(string prompt)
    signal requestEditAccount(var accountData)
    signal requestDeleteAccount(string accountId, string accountName)

    pageActions: [
        Action {
            text: qsTr("Add Account")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddAccount()
        },
        Action {
            text: qsTr("New Transaction")
            icon.source: FinlyTheme.icon("document-new")
            onTriggered: page.openAddTransaction()
        }
    ]

    property bool digestCollapsed: false
    property string digestText: ""

    Connections {
        target: AiSvc
        function onDigestGenerated(summary, error) {
            if (error && error.length > 0) {
                page.digestText = qsTr("Error generating digest: %1").arg(error)
            } else {
                page.digestText = summary
            }
        }
    }

    // Top KPI Row
    GridLayout {
        Layout.fillWidth: true
        columns: root.isWidescreen ? 4 : 1
        columnSpacing: FinlyTheme.largeSpacing
        rowSpacing: FinlyTheme.largeSpacing

        // Net Worth Card
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: FinlyTheme.smallSpacing
                Label {
                    text: qsTr("TOTAL NET WORTH")
                    font.pixelSize: 10
                    font.bold: true
                    opacity: 0.6
                }
                Label {
                    text: root.formatMoney(Accounts.totalNetWorth)
                    font.pixelSize: 22
                    font.bold: true
                    color: Accounts.totalNetWorth < 0 ? FinlyTheme.negativeTextColor : FinlyTheme.textColor
                }
                RowLayout {
                    spacing: FinlyTheme.largeSpacing
                    Label {
                        text: qsTr("Assets: %1").arg(root.formatMoney(Accounts.totalAssets))
                        font.pixelSize: 11
                        color: FinlyTheme.positiveTextColor
                    }
                    Label {
                        text: qsTr("Debt: %1").arg(root.formatMoney(Accounts.totalLiabilities))
                        font.pixelSize: 11
                        color: FinlyTheme.negativeTextColor
                    }
                }
            }
        }

        // Inflow Card
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: FinlyTheme.smallSpacing
                Label {
                    text: qsTr("TOTAL INFLOW")
                    font.pixelSize: 10
                    font.bold: true
                    opacity: 0.6
                }
                Label {
                    text: root.formatMoney(Transactions.totalInflow)
                    font.pixelSize: 22
                    font.bold: true
                    color: FinlyTheme.positiveTextColor
                }
                Label {
                    text: qsTr("Excludes transfers")
                    font.pixelSize: 11
                    opacity: 0.6
                }
            }
        }

        // Outflow Card
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: FinlyTheme.smallSpacing
                Label {
                    text: qsTr("TOTAL OUTFLOW")
                    font.pixelSize: 10
                    font.bold: true
                    opacity: 0.6
                }
                Label {
                    text: root.formatMoney(Transactions.totalOutflow)
                    font.pixelSize: 22
                    font.bold: true
                    color: FinlyTheme.negativeTextColor
                }
                Label {
                    text: qsTr("Savings Rate: %1%").arg(Transactions.savingsRate.toFixed(1))
                    font.pixelSize: 11
                    opacity: 0.75
                }
            }
        }

        // Attention / Status Card
        AppCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: FinlyTheme.smallSpacing
                Label {
                    text: qsTr("NEEDS ATTENTION")
                    font.pixelSize: 10
                    font.bold: true
                    opacity: 0.6
                }
                RowLayout {
                    spacing: FinlyTheme.largeSpacing
                    ToolButton {
                        text: qsTr("%1 Pending").arg(Transactions.pendingCount)
                        icon.source: FinlyTheme.icon("chronometer")
                        onClicked: page.navigateToTransactions("pending")
                    }
                    ToolButton {
                        text: qsTr("%1 Flagged").arg(Transactions.flaggedCount)
                        icon.source: FinlyTheme.icon("flag")
                        onClicked: page.navigateToTransactions("flagged")
                    }
                }
                Label {
                    text: qsTr("Net Cash Flow: %1").arg(root.formatMoney(Transactions.netCashFlow))
                    font.pixelSize: 11
                    color: Transactions.netCashFlow >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor
                }
            }
        }
    }

    // Conditional AI Financial Health Digest
    AppCard {
        visible: SettingsMgr.aiEnabled
        Layout.fillWidth: true

        contentItem: ColumnLayout {
            spacing: FinlyTheme.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: FinlyTheme.smallSpacing

                AppIcon {
                    iconName: "quickopen"
                    width: FinlyTheme.iconSizes.smallMedium
                    height: FinlyTheme.iconSizes.smallMedium
                }

                Label {
                    Layout.fillWidth: true
                    text: qsTr("AI Financial Health Digest")
                    font.bold: true
                    font.pixelSize: 14
                }

                ToolButton {
                    text: AiSvc.busy ? qsTr("Generating...") : qsTr("Refresh")
                    icon.source: FinlyTheme.icon("view-refresh")
                    enabled: !AiSvc.busy
                    onClicked: AiSvc.generateHealthDigest()
                }

                ToolButton {
                    text: qsTr("Ask Finly")
                    icon.source: FinlyTheme.icon("document-edit")
                    onClicked: page.openAskFinly(qsTr("Provide a full breakdown of my financial health digest."))
                }

                ToolButton {
                    icon.source: FinlyTheme.icon(page.digestCollapsed ? "arrow-down" : "arrow-up")
                    onClicked: page.digestCollapsed = !page.digestCollapsed
                }
            }

            Label {
                visible: !page.digestCollapsed
                Layout.fillWidth: true
                text: page.digestText.length > 0
                    ? page.digestText
                    : qsTr("Click Refresh to generate an AI summary of your spending trends, budgets, and savings rate.")
                wrapMode: Text.WordWrap
                opacity: page.digestText.length > 0 ? 0.95 : 0.75
            }
        }
    }

    // Two-column section: Category Breakdown & Accounts
    GridLayout {
        Layout.fillWidth: true
        columns: page.width > 900 ? 2 : 1
        columnSpacing: FinlyTheme.largeSpacing
        rowSpacing: FinlyTheme.largeSpacing

        // Category Breakdown
        AppCard {
            Layout.fillWidth: true
            Layout.fillHeight: true

            contentItem: ColumnLayout {
                spacing: FinlyTheme.mediumSpacing

                Label {
                    text: qsTr("Expense Breakdown by Category")
                    font.bold: true
                    font.pixelSize: 14
                }

                Label {
                    visible: Transactions.categoryBreakdown().length === 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("No expenses recorded yet.")
                    opacity: 0.6
                }

                Repeater {
                    model: Transactions.categoryBreakdown()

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
                                color: modelData.color || FinlyTheme.highlightColor
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData.name
                                font.bold: true
                            }
                            Label {
                                text: root.formatMoney(modelData.amount) + " (" + modelData.percentage + "%)"
                                font.pixelSize: 12
                                opacity: 0.8
                            }
                        }

                        ProgressBar {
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
        AppCard {
            Layout.fillWidth: true
            Layout.fillHeight: true

            contentItem: ColumnLayout {
                spacing: FinlyTheme.mediumSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Accounts")
                        font.bold: true
                        font.pixelSize: 14
                    }
                    ToolButton {
                        text: qsTr("+ Add")
                        onClicked: page.openAddAccount()
                    }
                }

                Label {
                    visible: Accounts.count === 0
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("No accounts added yet.")
                    opacity: 0.6
                }

                Repeater {
                    model: Accounts

                    delegate: ItemDelegate {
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

                        Menu {
                            id: dashAccContextMenu

                            MenuItem {
                                text: qsTr("Edit Account")
                                icon.source: FinlyTheme.icon("document-edit")
                                onTriggered: page.requestEditAccount({
                                    accountId: dashAccDelegate.accountId,
                                    name: dashAccDelegate.name,
                                    accountType: dashAccDelegate.accountType,
                                    balance: dashAccDelegate.balance
                                })
                            }

                            MenuItem {
                                text: qsTr("Delete Account")
                                icon.source: FinlyTheme.icon("edit-delete")
                                onTriggered: page.requestDeleteAccount(dashAccDelegate.accountId, dashAccDelegate.name)
                            }
                        }

                        contentItem: RowLayout {
                            spacing: FinlyTheme.smallSpacing
                            AppIcon {
                                iconName: {
                                    switch (accountType) {
                                    case "credit": return "view-financial-account-liability"
                                    case "savings": return "view-financial-account-savings"
                                    case "investment": return "view-financial-account-investment"
                                    case "loan": return "view-financial-account-loan"
                                    default: return "view-bank"
                                    }
                                }
                            }
                            Label {
                                Layout.fillWidth: true
                                text: name
                            }
                            Label {
                                text: root.formatMoney(balance)
                                font.bold: true
                                color: balance < 0 ? FinlyTheme.negativeTextColor : FinlyTheme.textColor
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }

    // Recent Transactions
    AppCard {
        Layout.fillWidth: true

        contentItem: ColumnLayout {
            spacing: FinlyTheme.mediumSpacing

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: qsTr("Recent Transactions")
                    font.bold: true
                    font.pixelSize: 14
                }
                ToolButton {
                    text: qsTr("View All →")
                    onClicked: page.navigateToTransactions("all")
                }
            }

            Label {
                visible: Transactions.count === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: qsTr("No transactions yet. Click New Transaction to record your first entry.")
                opacity: 0.6
            }

            Repeater {
                model: Transactions

                delegate: ItemDelegate {
                    required property int index
                    required property string date
                    required property string payee
                    required property string category
                    required property string account
                    required property double amount
                    required property string txType

                    visible: index < 8
                    Layout.fillWidth: true
                    onClicked: page.navigateToTransactions("all")

                    contentItem: RowLayout {
                        spacing: FinlyTheme.mediumSpacing
                        Label {
                            text: date
                            font.pixelSize: 11
                            opacity: 0.65
                            Layout.preferredWidth: 85
                        }
                        Label {
                            Layout.fillWidth: true
                            text: payee
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Label {
                            text: category
                            font.pixelSize: 11
                            opacity: 0.75
                        }
                        Label {
                            text: account
                            font.pixelSize: 11
                            opacity: 0.65
                        }
                        Label {
                            text: (amount > 0 && txType !== "transfer" ? "+" : "") + root.formatMoney(amount)
                            font.bold: true
                            color: txType === "transfer"
                                ? FinlyTheme.textColor
                                : (amount >= 0 ? FinlyTheme.positiveTextColor : FinlyTheme.negativeTextColor)
                        }
                    }
                }
            }
        }
    }
}
