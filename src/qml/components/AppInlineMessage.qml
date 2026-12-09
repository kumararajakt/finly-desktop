import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: msg

    enum Type {
        Information,
        Positive,
        Warning,
        Error
    }

    property int type: AppInlineMessage.Information
    property string text: ""
    property list<Action> actions

    readonly property color accentColor: {
        switch (type) {
        case AppInlineMessage.Positive: return FinlyTheme.positiveTextColor
        case AppInlineMessage.Warning: return FinlyTheme.neutralTextColor
        case AppInlineMessage.Error: return FinlyTheme.negativeTextColor
        default: return FinlyTheme.highlightColor
        }
    }

    implicitHeight: row.implicitHeight + FinlyTheme.mediumSpacing * 2
    radius: 6
    color: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.1)
    border.color: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.4)
    border.width: 1

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: FinlyTheme.mediumSpacing
        spacing: FinlyTheme.mediumSpacing

        Label {
            Layout.fillWidth: true
            text: msg.text
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: msg.actions
            delegate: Button {
                required property Action modelData
                action: modelData
            }
        }
    }
}
