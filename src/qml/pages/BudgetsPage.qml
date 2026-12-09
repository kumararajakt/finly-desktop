import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppPage {
    id: page

    title: qsTr("Budgets")

    property string statusFilter: "all"

    signal openAddBudget()
    signal openEditBudget(var budgetData)
    signal navigateToCategoryTransactions(string categoryName)

    pageActions: [
        Action {
            text: qsTr("Create Budget")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddBudget()
        }
    ]

    // Overall Summary Card
    AppCard {
        Layout.fillWidth: true

        contentItem: ColumnLayout {
            spacing: FinlyTheme.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: FinlyTheme.largeSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("TOTAL BUDGETED"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                    Label { text: root.formatMoney(Budgets.totalBudget); font.pixelSize: 20; font.bold: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("TOTAL SPENT"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                    Label { text: root.formatMoney(Budgets.totalSpent); font.pixelSize: 20; font.bold: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("REMAINING"); font.pixelSize: 10; font.bold: true; opacity: 0.6 }
                    Label {
                        text: root.formatMoney(Budgets.totalRemaining)
                        font.pixelSize: 20
                        font.bold: true
                        color: Budgets.totalRemaining < 0 ? FinlyTheme.negativeTextColor : FinlyTheme.positiveTextColor
                    }
                }
            }

            ProgressBar {
                Layout.fillWidth: true
                from: 0
                to: 100
                value: Budgets.overallPercentage
            }
        }
    }

    // Status Filter Tabs
    Flow {
        Layout.fillWidth: true
        spacing: FinlyTheme.smallSpacing

        Repeater {
            model: [
                { id: "all", label: qsTr("All (%1)").arg(Budgets.count) },
                { id: "healthy", label: qsTr("Healthy (%1)").arg(Budgets.healthyCount) },
                { id: "warning", label: qsTr("Warning (%1)").arg(Budgets.warningCount) },
                { id: "over", label: qsTr("Over Budget (%1)").arg(Budgets.overCount) }
            ]

            delegate: Button {
                required property var modelData
                text: modelData.label
                checkable: true
                checked: page.statusFilter === modelData.id
                onClicked: page.statusFilter = modelData.id
            }
        }
    }

    // Empty State
    AppPlaceholder {
        visible: Budgets.count === 0
        Layout.fillWidth: true
        Layout.topMargin: FinlyTheme.gridUnit * 3
        iconName: "office-chart-pie"
        text: qsTr("No budgets configured")
        explanation: qsTr("Set monthly spending limits for your categories to track progress.")
        helpfulAction: Action {
            text: qsTr("Create First Budget")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddBudget()
        }
    }

    // Budget Cards Grid
    GridLayout {
        Layout.fillWidth: true
        columns: Math.max(1, Math.min(3, Math.floor(page.width / 300)))
        columnSpacing: FinlyTheme.largeSpacing
        rowSpacing: FinlyTheme.largeSpacing

        Repeater {
            model: Budgets

            delegate: AppCard {
                id: bCard
                required property string budgetId
                required property string category
                required property double limit
                required property string period
                required property string color
                required property double spent
                required property double remaining
                required property int percentage
                required property string status

                Layout.fillWidth: true
                visible: page.statusFilter === "all" || page.statusFilter === status

                contentItem: ColumnLayout {
                    spacing: FinlyTheme.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            color: bCard.color || FinlyTheme.highlightColor
                        }
                        Label {
                            Layout.fillWidth: true
                            text: bCard.category
                            font.bold: true
                            font.pixelSize: 14
                        }
                        ToolButton {
                            icon.source: FinlyTheme.icon("document-edit")
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Edit Limit")
                            onClicked: page.openEditBudget({
                                id: bCard.budgetId,
                                category: bCard.category,
                                limit: bCard.limit,
                                color: bCard.color,
                                period: bCard.period
                            })
                        }
                        ToolButton {
                            icon.source: FinlyTheme.icon("edit-delete")
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Delete Budget")
                            onClicked: Budgets.deleteBudget(bCard.budgetId)
                        }
                    }

                    ProgressBar {
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        value: Math.min(100, bCard.percentage)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("%1 of %2 (%3%)")
                                .arg(root.formatMoney(bCard.spent))
                                .arg(root.formatMoney(bCard.limit))
                                .arg(bCard.percentage)
                            font.pixelSize: 12
                        }
                        Label {
                            text: bCard.status === "over"
                                ? qsTr("Over by %1").arg(root.formatMoney(Math.abs(bCard.remaining)))
                                : qsTr("%1 left").arg(root.formatMoney(bCard.remaining))
                            font.pixelSize: 12
                            font.bold: true
                            color: bCard.status === "over"
                                ? FinlyTheme.negativeTextColor
                                : (bCard.status === "warning" ? FinlyTheme.neutralTextColor : FinlyTheme.positiveTextColor)
                        }
                    }

                    ToolButton {
                        text: qsTr("View Transactions →")
                        onClicked: page.navigateToCategoryTransactions(bCard.category)
                    }
                }
            }
        }
    }
}
