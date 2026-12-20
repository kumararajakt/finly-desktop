import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var editingBudget: null
    property string selectedColor: "#5842e3"

    readonly property bool isEditing: editingBudget !== null
    readonly property var colorSwatches: ["#5842e3", "#2563eb", "#10b981", "#f59e0b", "#ef4444", "#ec4899", "#8b5cf6", "#06b6d4"]

    title: isEditing ? qsTr("Edit Budget") : qsTr("Create Budget")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 420

    onOpened: {
        var cats = Categories.categoryNames()
        cats.push("__custom__")
        catCombo.model = cats
        if (isEditing) {
            var idx = cats.indexOf(editingBudget.category)
            if (idx >= 0) {
                catCombo.currentIndex = idx
                customCatField.text = ""
            } else {
                catCombo.currentIndex = cats.length - 1
                customCatField.text = editingBudget.category
            }
            limitField.text = String(editingBudget.limit)
            selectedColor = editingBudget.color || "#5842e3"
        } else {
            catCombo.currentIndex = 0
            customCatField.text = ""
            limitField.text = ""
            selectedColor = "#5842e3"
        }
    }

    onAccepted: {
        var catName = catCombo.currentText === "__custom__" ? customCatField.text.trim() : catCombo.currentText
        var lim = parseFloat(limitField.text) || 0.0
        if (catName.length === 0 || lim <= 0) return

        if (isEditing) {
            Budgets.updateBudget(editingBudget.id, catName, lim, selectedColor, "monthly")
        } else {
            Budgets.addBudget(catName, lim, selectedColor, "monthly")
        }
    }

    bodyContent: [
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Category:") }
            AppComboBox {
                id: catCombo
                Layout.fillWidth: true
                labelFormatter: function(t) { return t === "__custom__" ? qsTr("+ Custom Category...") : t }
            }

            Label {
                visible: catCombo.currentText === "__custom__"
                text: qsTr("Custom Name:")
            }
            TextField {
                id: customCatField
                visible: catCombo.currentText === "__custom__"
                Layout.fillWidth: true
                placeholderText: qsTr("Type custom category name...")
            }

            Label { text: qsTr("Monthly Limit (%1):").arg(SettingsMgr.currencySymbol) }
            TextField {
                id: limitField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. 500")
                validator: DoubleValidator { bottom: 1 }
            }

            Label { text: qsTr("Color:") }
            RowLayout {
                spacing: 8
                Repeater {
                    model: dialog.colorSwatches
                    delegate: Rectangle {
                        required property string modelData
                        width: 24
                        height: 24
                        radius: 12
                        color: modelData
                        border.width: dialog.selectedColor === modelData ? 2 : 0
                        border.color: FinlyTheme.textColor
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: dialog.selectedColor = modelData
                        }
                    }
                }
            }
        }
    ]
}
