import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var editingCategory: null
    property string catType: "expense"
    property string selectedColor: "#5842e3"

    readonly property bool isEditing: editingCategory !== null
    readonly property string trimmedName: nameField.text.trim()
    readonly property bool isDuplicate: trimmedName.length > 0 && Categories.categoryExists(trimmedName, isEditing ? editingCategory.id : "")
    readonly property bool canSave: trimmedName.length > 0 && !isDuplicate
    readonly property var colorSwatches: ["#2563eb", "#10b981", "#f59e0b", "#ef4444", "#8b5cf6", "#ec4899", "#06b6d4", "#64748b"]

    title: isEditing ? qsTr("Edit Category") : qsTr("New Category")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 440

    function syncOkEnabled() {
        var btn = standardButton(Dialog.Ok)
        if (btn) btn.enabled = dialog.canSave
    }

    onCanSaveChanged: syncOkEnabled()

    onOpened: {
        if (isEditing) {
            nameField.text = editingCategory.name
            catType = editingCategory.type || "expense"
            selectedColor = editingCategory.color || "#5842e3"
            descField.text = editingCategory.description || ""
        } else {
            nameField.text = ""
            catType = "expense"
            selectedColor = "#5842e3"
            descField.text = ""
        }
        syncOkEnabled()
        nameField.forceActiveFocus()
    }

    onAccepted: {
        if (!canSave) return
        if (isEditing) {
            Categories.updateCategory(editingCategory.id, trimmedName, catType, selectedColor, descField.text)
        } else {
            Categories.addCategory(trimmedName, catType, selectedColor, descField.text)
        }
    }

    bodyContent: [
        AppInlineMessage {
            visible: dialog.isDuplicate
            Layout.fillWidth: true
            type: AppInlineMessage.Warning
            text: qsTr("A category named \"%1\" already exists.").arg(dialog.trimmedName)
        },

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Name:") }
            TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Groceries, Gym, Freelance")
            }

            Label { text: qsTr("Type:") }
            RowLayout {
                spacing: FinlyTheme.smallSpacing
                Repeater {
                    model: [
                        { id: "expense", label: qsTr("Expense") },
                        { id: "income", label: qsTr("Income") },
                        { id: "both", label: qsTr("Both") }
                    ]
                    delegate: Button {
                        required property var modelData
                        text: modelData.label
                        checkable: true
                        checked: dialog.catType === modelData.id
                        onClicked: dialog.catType = modelData.id
                    }
                }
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
                        radius: 6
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

            Label { text: qsTr("Description:") }
            TextField {
                id: descField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. Daily coffee, office lunches")
            }
        }
    ]
}
