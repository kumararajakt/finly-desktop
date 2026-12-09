import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Drawer {
    id: drawer

    edge: Qt.RightEdge
    modal: true
    visible: SettingsMgr.aiEnabled && opened
    width: Math.min(440, root.width * 0.85)
    height: root.height
    padding: 0

    property var messages: []
    property var attachedTransactions: []
    property string initialPrompt: ""

    signal openAiSettings()

    onOpened: {
        if (initialPrompt.length > 0) {
            var p = initialPrompt
            initialPrompt = ""
            sendMessage(p)
        }
        chatInput.forceActiveFocus()
    }

    function sendMessage(text) {
        var trimmed = text.trim()
        if (trimmed.length === 0 || AiSvc.busy) return

        var copy = drawer.messages.slice()
        var history = copy.map(function(m) { return { role: m.role, content: m.content } })
        copy.push({ role: "user", content: trimmed })
        drawer.messages = copy
        chatInput.text = ""

        AiSvc.sendChatMessage(trimmed, history, drawer.attachedTransactions)
    }

    Connections {
        target: SettingsMgr
        function onAiConfigChanged() {
            if (!SettingsMgr.aiEnabled) {
                drawer.close()
            }
        }
    }

    Connections {
        target: AiSvc
        function onChatResponseReceived(reply, error) {
            var copy = drawer.messages.slice()
            if (error && error.length > 0) {
                copy.push({ role: "assistant", content: qsTr("Error: %1").arg(error) })
            } else {
                copy.push({ role: "assistant", content: reply })
            }
            drawer.messages = copy
        }
    }

    contentItem: ColumnLayout {
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: FinlyTheme.largeSpacing
            spacing: FinlyTheme.smallSpacing

            AppIcon {
                iconName: "quickopen"
                width: FinlyTheme.iconSizes.smallMedium
                height: FinlyTheme.iconSizes.smallMedium
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: qsTr("Ask Finly AI"); font.bold: true; font.pixelSize: 14 }
                Label { text: qsTr("Provider: %1").arg(SettingsMgr.aiProvider); font.pixelSize: 11; opacity: 0.65 }
            }

            ToolButton {
                icon.source: FinlyTheme.icon("edit-clear")
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Clear conversation")
                onClicked: drawer.messages = []
            }
            ToolButton {
                icon.source: FinlyTheme.icon("configure")
                ToolTip.visible: hovered
                ToolTip.text: qsTr("AI Assistant Settings")
                onClicked: drawer.openAiSettings()
            }
            ToolButton {
                icon.source: FinlyTheme.icon("window-close")
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Close drawer")
                onClicked: drawer.close()
            }
        }

        AppSeparator {}

        // Chat Body
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            ColumnLayout {
                width: parent.width
                spacing: FinlyTheme.mediumSpacing

                // Empty State with Starter Prompts
                ColumnLayout {
                    visible: drawer.messages.length === 0
                    Layout.fillWidth: true
                    Layout.margins: FinlyTheme.largeSpacing
                    spacing: FinlyTheme.smallSpacing

                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Ask anything about your spending, budgets, net worth, or loans.")
                        wrapMode: Text.WordWrap
                        opacity: 0.75
                    }

                    Repeater {
                        model: [
                            qsTr("What is my top spending category and how can I cut back?"),
                            qsTr("Am I on track with my budgets this month?"),
                            qsTr("Summarize my current net worth and cash flow.")
                        ]
                        delegate: Button {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            onClicked: drawer.sendMessage(modelData)
                        }
                    }
                }

                // Message Bubbles
                Repeater {
                    model: drawer.messages
                    delegate: AppCard {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: modelData.role === "user" ? FinlyTheme.gridUnit * 2 : FinlyTheme.largeSpacing
                        Layout.rightMargin: modelData.role === "assistant" ? FinlyTheme.gridUnit * 2 : FinlyTheme.largeSpacing

                        contentItem: ColumnLayout {
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    Layout.fillWidth: true
                                    text: modelData.role === "user" ? qsTr("You") : qsTr("Finly AI")
                                    font.pixelSize: 10
                                    font.bold: true
                                    opacity: 0.65
                                }
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData.content
                                wrapMode: Text.WordWrap
                                textFormat: Text.PlainText
                            }
                        }
                    }
                }

                BusyIndicator {
                    visible: AiSvc.busy
                    running: AiSvc.busy
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }

        // Attached Transactions Bar
        AppInlineMessage {
            visible: drawer.attachedTransactions.length > 0
            Layout.fillWidth: true
            Layout.margins: FinlyTheme.smallSpacing
            type: AppInlineMessage.Information
            text: qsTr("%1 transaction(s) attached as context").arg(drawer.attachedTransactions.length)
            actions: [
                Action {
                    text: qsTr("Clear")
                    onTriggered: drawer.attachedTransactions = []
                }
            ]
        }

        AppSeparator {}

        // Input Bar
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: FinlyTheme.largeSpacing
            spacing: FinlyTheme.smallSpacing

            TextField {
                id: chatInput
                Layout.fillWidth: true
                placeholderText: drawer.attachedTransactions.length > 0
                    ? qsTr("Ask about selected transactions...")
                    : qsTr("Ask Finly about your finances...")
                onAccepted: drawer.sendMessage(text)
            }

            Button {
                icon.source: FinlyTheme.icon("document-send")
                text: qsTr("Send")
                highlighted: true
                enabled: !AiSvc.busy && chatInput.text.trim().length > 0
                onClicked: drawer.sendMessage(chatInput.text)
            }
        }
    }
}
