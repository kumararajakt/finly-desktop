import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

TextField {
    id: field

    rightPadding: clearBtn.visible ? clearBtn.width + FinlyTheme.smallSpacing * 2 : FinlyTheme.mediumSpacing

    ToolButton {
        id: clearBtn
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: field.text.length > 0
        icon.source: FinlyTheme.icon("edit-clear")
        text: "✕"
        display: AbstractButton.IconOnly
        onClicked: field.text = ""
    }
}
