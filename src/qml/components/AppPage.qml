import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Page {
    id: page

    property list<Action> pageActions
    default property alias pageContent: contentContainer.data

    header: ToolBar {
        implicitHeight: 48

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: FinlyTheme.largeSpacing
            anchors.rightMargin: FinlyTheme.largeSpacing
            spacing: FinlyTheme.mediumSpacing

            ToolButton {
                visible: !root.isWidescreen
                icon.source: FinlyTheme.icon("application-menu")
                text: "☰"
                display: AbstractButton.IconOnly
                onClicked: root.toggleSidebar()
            }

            Label {
                Layout.fillWidth: true
                text: page.title
                font.pixelSize: 16
                font.bold: true
                elide: Text.ElideRight
            }

            Repeater {
                model: page.pageActions

                delegate: Button {
                    required property Action modelData
                    action: modelData
                    visible: modelData.enabled !== undefined ? true : true
                }
            }
        }
    }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            id: contentContainer
            width: parent.width - FinlyTheme.largeSpacing * 2
            x: FinlyTheme.largeSpacing
            y: FinlyTheme.largeSpacing
            spacing: FinlyTheme.largeSpacing
        }
    }
}
