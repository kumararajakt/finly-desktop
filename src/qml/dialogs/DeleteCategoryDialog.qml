import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var targetCategory: null

    readonly property int affectedCount: targetCategory ? (targetCategory.txCount || 0) : 0

    title: qsTr("Delete Category")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 420

    onOpened: {
        if (targetCategory) {
            var others = Categories.categoryNames().filter(function(n) {
                return n !== targetCategory.name
            })
            reassignCombo.model = others
            var defIdx = others.indexOf("Other")
            reassignCombo.currentIndex = defIdx >= 0 ? defIdx : 0
        }
    }

    onAccepted: {
        if (!targetCategory) return
        if (affectedCount > 0) {
            Categories.deleteCategory(targetCategory.id, reassignCombo.currentText)
        } else {
            Categories.deleteCategory(targetCategory.id, "")
        }
    }

    bodyContent: [
        AppInlineMessage {
            visible: dialog.affectedCount > 0
            Layout.fillWidth: true
            type: AppInlineMessage.Warning
            text: qsTr("%1 transaction(s) are currently assigned to \"%2\". Select a category to move them to before deleting.")
                .arg(dialog.affectedCount)
                .arg(dialog.targetCategory ? dialog.targetCategory.name : "")
        },

        Label {
            visible: dialog.affectedCount === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr("Are you sure you want to delete \"%1\"? There are no transactions assigned to it.")
                .arg(dialog.targetCategory ? dialog.targetCategory.name : "")
        },

        GridLayout {
            visible: dialog.affectedCount > 0
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Move transactions to:") }
            AppComboBox {
                id: reassignCombo
                Layout.fillWidth: true
            }
        }
    ]
}
