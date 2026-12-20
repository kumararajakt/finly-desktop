import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property var targetCategory: null
    property var replacementOptions: []

    readonly property int affectedCount: targetCategory ? (targetCategory.txCount || 0) : 0
    readonly property bool blockedByLastCategory: affectedCount > 0 && replacementOptions.length === 0

    title: qsTr("Delete Category")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 420

    onOpened: {
        if (targetCategory) {
            var others = Categories.categoryNames().filter(function(n) {
                return n !== targetCategory.name
            })
            replacementOptions = others
            reassignCombo.model = others
            var defIdx = others.indexOf("Other")
            reassignCombo.currentIndex = defIdx >= 0 ? defIdx : 0
        } else {
            replacementOptions = []
        }
        var okBtn = standardButton(Dialog.Ok)
        if (okBtn) okBtn.enabled = !blockedByLastCategory
    }

    onAccepted: {
        if (!targetCategory || blockedByLastCategory) return
        if (affectedCount > 0) {
            Categories.deleteCategory(targetCategory.id, reassignCombo.currentText)
        } else {
            Categories.deleteCategory(targetCategory.id, "")
        }
    }

    bodyContent: [
        AppInlineMessage {
            visible: dialog.blockedByLastCategory
            Layout.fillWidth: true
            type: AppInlineMessage.Error
            text: qsTr("Cannot delete \"%1\" because it is the only remaining category and has %2 transaction(s) assigned. Create another category first.")
                .arg(dialog.targetCategory ? dialog.targetCategory.name : "")
                .arg(dialog.affectedCount)
        },

        AppInlineMessage {
            visible: dialog.affectedCount > 0 && !dialog.blockedByLastCategory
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
            visible: dialog.affectedCount > 0 && !dialog.blockedByLastCategory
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
