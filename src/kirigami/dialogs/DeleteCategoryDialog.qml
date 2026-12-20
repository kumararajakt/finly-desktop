import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.Dialog {
    id: dialog

    property var targetCategory: null
    property var replacementOptions: []

    readonly property int affectedCount: targetCategory ? (targetCategory.txCount || 0) : 0
    readonly property bool blockedByLastCategory: affectedCount > 0 && replacementOptions.length === 0

    title: i18n("Delete Category")
    standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
    preferredWidth: 420
    padding: Kirigami.Units.largeSpacing

    onOpened: {
        if (targetCategory) {
            var others = Categories.categoryNames().filter(function(n) {
                return n !== targetCategory.name;
            });
            replacementOptions = others;
            reassignCombo.model = others;
            var defIdx = others.indexOf("Other");
            reassignCombo.currentIndex = defIdx >= 0 ? defIdx : 0;
        } else {
            replacementOptions = [];
        }
        var okBtn = standardButton(Kirigami.Dialog.Ok);
        if (okBtn) okBtn.enabled = !blockedByLastCategory;
    }

    onAccepted: {
        if (!targetCategory || blockedByLastCategory) return;
        if (affectedCount > 0) {
            Categories.deleteCategory(targetCategory.id, reassignCombo.currentText);
        } else {
            Categories.deleteCategory(targetCategory.id, "");
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.mediumSpacing

        Kirigami.InlineMessage {
            visible: dialog.blockedByLastCategory
            Layout.fillWidth: true
            type: Kirigami.MessageType.Error
            text: i18n("Cannot delete \"%1\" because it is the only remaining category and has %2 transaction(s) assigned. Create another category first.",
                       dialog.targetCategory ? dialog.targetCategory.name : "",
                       dialog.affectedCount)
        }

        Kirigami.InlineMessage {
            visible: dialog.affectedCount > 0 && !dialog.blockedByLastCategory
            Layout.fillWidth: true
            type: Kirigami.MessageType.Warning
            text: i18n("%1 transaction(s) are currently assigned to \"%2\". Select a category to move them to before deleting.",
                       dialog.affectedCount,
                       dialog.targetCategory ? dialog.targetCategory.name : "")
        }

        Controls.Label {
            visible: dialog.affectedCount === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Are you sure you want to delete \"%1\"? There are no transactions assigned to it.",
                       dialog.targetCategory ? dialog.targetCategory.name : "")
        }

        Kirigami.FormLayout {
            visible: dialog.affectedCount > 0 && !dialog.blockedByLastCategory
            Layout.fillWidth: true

            FinlyComboBox {
                id: reassignCombo
                Kirigami.FormData.label: i18n("Move transactions to:")
                Layout.fillWidth: true
            }
        }
    }
}
