import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: placeholder

    property string iconName: ""
    property string text: ""
    property string explanation: ""
    property Action helpfulAction: null

    spacing: FinlyTheme.mediumSpacing

    AppIcon {
        visible: placeholder.iconName.length > 0
        Layout.alignment: Qt.AlignHCenter
        iconName: placeholder.iconName
        width: FinlyTheme.iconSizes.large
        height: FinlyTheme.iconSizes.large
        opacity: 0.45
    }

    Label {
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: placeholder.text
        font.pixelSize: 16
        font.bold: true
        wrapMode: Text.WordWrap
    }

    Label {
        visible: placeholder.explanation.length > 0
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: placeholder.explanation
        opacity: 0.7
        wrapMode: Text.WordWrap
    }

    Button {
        visible: placeholder.helpfulAction !== null
        Layout.alignment: Qt.AlignHCenter
        action: placeholder.helpfulAction
    }
}
