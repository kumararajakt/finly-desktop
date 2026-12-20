import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Page {
    id: page

    property list<Action> pageActions
    property bool scrollable: true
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

    Flickable {
        id: pageScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: page.scrollable ? contentContainer.implicitHeight + FinlyTheme.largeSpacing * 2 : height
        interactive: page.scrollable
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ScrollBar.vertical: ScrollBar {
            policy: page.scrollable ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
        }

        ColumnLayout {
            id: contentContainer
            x: FinlyTheme.largeSpacing
            y: FinlyTheme.largeSpacing
            width: pageScroll.width - FinlyTheme.largeSpacing * 2
            height: page.scrollable ? implicitHeight : Math.max(0, pageScroll.height - FinlyTheme.largeSpacing * 2)
            spacing: FinlyTheme.largeSpacing
        }
    }
}
