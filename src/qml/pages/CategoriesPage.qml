import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppPage {
    id: page

    title: qsTr("Categories")

    property string searchQuery: ""
    property string typeFilter: "all"

    signal openAddCategory()
    signal openEditCategory(var categoryData)
    signal openDeleteCategory(var categoryData)
    signal navigateToCategoryTransactions(string categoryName)

    pageActions: [
        Action {
            text: qsTr("New Category")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddCategory()
        }
    ]

    // Search & Filter Bar
    GridLayout {
        Layout.fillWidth: true
        columns: root.isWidescreen ? 2 : 1
        columnSpacing: FinlyTheme.smallSpacing
        rowSpacing: FinlyTheme.smallSpacing

        AppSearchField {
            Layout.fillWidth: true
            placeholderText: qsTr("Search categories...")
            onTextChanged: page.searchQuery = text.toLowerCase().trim()
        }

        Flow {
            Layout.fillWidth: !root.isWidescreen
            spacing: FinlyTheme.smallSpacing

            Repeater {
                model: [
                    { id: "all", label: qsTr("All (%1)").arg(Categories.count) },
                    { id: "expense", label: qsTr("Expense (%1)").arg(Categories.expenseCategoriesCount) },
                    { id: "income", label: qsTr("Income (%1)").arg(Categories.incomeCategoriesCount) }
                ]

                delegate: Button {
                    required property var modelData
                    text: modelData.label
                    checkable: true
                    checked: page.typeFilter === modelData.id
                    onClicked: page.typeFilter = modelData.id
                }
            }
        }
    }

    AppPlaceholder {
        visible: Categories.count === 0
        Layout.fillWidth: true
        Layout.topMargin: FinlyTheme.gridUnit * 3
        iconName: "tag"
        text: qsTr("No categories")
        helpfulAction: Action {
            text: qsTr("Create Category")
            icon.source: FinlyTheme.icon("list-add")
            onTriggered: page.openAddCategory()
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: Math.max(1, Math.min(3, Math.floor(page.width / 300)))
        columnSpacing: FinlyTheme.largeSpacing
        rowSpacing: FinlyTheme.largeSpacing

        Repeater {
            model: Categories

            delegate: AppCard {
                id: catCard
                required property string categoryId
                required property string name
                required property string color
                required property string categoryType
                required property string description
                required property int txCount
                required property double totalSpend
                required property double totalIncome

                readonly property bool matchesType: page.typeFilter === "all"
                    || categoryType === page.typeFilter
                    || categoryType === "both"
                readonly property bool matchesSearch: page.searchQuery === ""
                    || name.toLowerCase().indexOf(page.searchQuery) !== -1
                    || description.toLowerCase().indexOf(page.searchQuery) !== -1

                Layout.fillWidth: true
                visible: matchesType && matchesSearch

                contentItem: ColumnLayout {
                    spacing: FinlyTheme.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            color: catCard.color || FinlyTheme.highlightColor
                        }
                        Label {
                            Layout.fillWidth: true
                            text: catCard.name
                            font.bold: true
                            font.pixelSize: 14
                        }
                        Label {
                            text: catCard.categoryType.toUpperCase()
                            font.pixelSize: 10
                            font.bold: true
                            opacity: 0.65
                        }
                        ToolButton {
                            icon.source: FinlyTheme.icon("document-edit")
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Edit Category")
                            onClicked: page.openEditCategory({
                                id: catCard.categoryId,
                                name: catCard.name,
                                color: catCard.color,
                                type: catCard.categoryType,
                                description: catCard.description
                            })
                        }
                        ToolButton {
                            icon.source: FinlyTheme.icon("edit-delete")
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Delete Category")
                            onClicked: page.openDeleteCategory({
                                id: catCard.categoryId,
                                name: catCard.name,
                                txCount: catCard.txCount
                            })
                        }
                    }

                    Label {
                        visible: catCard.description.length > 0
                        Layout.fillWidth: true
                        text: catCard.description
                        font.pixelSize: 11
                        opacity: 0.7
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("%1 transactions").arg(catCard.txCount)
                            font.pixelSize: 11
                            opacity: 0.7
                        }
                        Label {
                            visible: catCard.totalSpend > 0
                            text: "-" + root.formatMoney(catCard.totalSpend)
                            font.pixelSize: 12
                            font.bold: true
                            color: FinlyTheme.negativeTextColor
                        }
                        Label {
                            visible: catCard.totalIncome > 0
                            text: "+" + root.formatMoney(catCard.totalIncome)
                            font.pixelSize: 12
                            font.bold: true
                            color: FinlyTheme.positiveTextColor
                        }
                    }

                    ToolButton {
                        text: qsTr("View Transactions →")
                        onClicked: page.navigateToCategoryTransactions(catCard.name)
                    }
                }
            }
        }
    }
}
