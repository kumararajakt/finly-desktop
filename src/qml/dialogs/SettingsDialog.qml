import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    property int activeTab: 0
    property string selectedTheme: SettingsMgr.theme
    property string selectedProvider: "ollama"
    property bool showApiKey: false
    property var pendingReminderSchedule: ({})

    title: qsTr("Settings")
    standardButtons: Dialog.Ok | Dialog.Cancel
    preferredWidth: 560

    onOpened: {
        selectedTheme = SettingsMgr.theme
        nameField.text = SettingsMgr.userName
        var countries = SettingsMgr.countries
        var cIdx = 0
        for (var i = 0; i < countries.length; ++i) {
            if (countries[i].country === SettingsMgr.country) {
                cIdx = i
                break
            }
        }
        countryCombo.currentIndex = cIdx

        var cfg = SettingsMgr.aiConfig
        aiEnabledSwitch.checked = cfg.enabled || false
        selectedProvider = cfg.provider || "ollama"
        ollamaEndpointField.text = cfg.ollamaEndpoint || "http://localhost:11434"
        ollamaModelField.text = cfg.ollamaModel || "llama3.2"
        geminiKeyField.text = cfg.geminiApiKey || ""
        geminiModelField.text = cfg.geminiModel || "gemini-1.5-flash"
        openaiKeyField.text = cfg.openaiApiKey || ""
        openaiModelField.text = cfg.openaiModel || "gpt-4o-mini"
        anthropicKeyField.text = cfg.anthropicApiKey || ""
        anthropicModelField.text = cfg.anthropicModel || "claude-3-5-haiku-20241022"

        var rem = ReminderSvc.config
        reminderEnabledSwitch.checked = rem.enabled || false
        reminderTitleField.text = rem.title || qsTr("Finly Reminder")
        reminderMessageField.text = rem.message || qsTr("Time to log today's expenses and review your budgets!")
        pendingReminderSchedule = rem
        traySwitch.checked = SettingsMgr.minimizeToTray
    }

    onAccepted: {
        SettingsMgr.theme = selectedTheme
        SettingsMgr.minimizeToTray = traySwitch.checked
        var curr = SettingsMgr.currencyForCountry(countryCombo.currentValue)
        SettingsMgr.saveProfile(nameField.text.trim(), countryCombo.currentValue, curr.currencyCode, curr.symbol)
        SettingsMgr.saveAIConfig({
            enabled: aiEnabledSwitch.checked,
            provider: selectedProvider,
            ollamaEndpoint: ollamaEndpointField.text.trim(),
            ollamaModel: ollamaModelField.text.trim(),
            geminiApiKey: geminiKeyField.text.trim(),
            geminiModel: geminiModelField.text.trim(),
            openaiApiKey: openaiKeyField.text.trim(),
            openaiModel: openaiModelField.text.trim(),
            anthropicApiKey: anthropicKeyField.text.trim(),
            anthropicModel: anthropicModelField.text.trim()
        })
        var remPayload = Object.assign({}, pendingReminderSchedule, {
            enabled: reminderEnabledSwitch.checked,
            title: reminderTitleField.text.trim(),
            message: reminderMessageField.text.trim()
        })
        ReminderSvc.saveConfig(remPayload)
    }

    Connections {
        target: AiSvc
        function onTestConnectionFinished(success, message, models) {
            if (dialog.opened) root.showPassiveNotification(message)
        }
        function onOllamaModelsDetected(models, error) {
            if (!dialog.opened) return
            if (error && error.length > 0) {
                root.showPassiveNotification(qsTr("Ollama error: %1").arg(error))
            } else if (models.length > 0) {
                ollamaModelField.text = models[0]
                root.showPassiveNotification(qsTr("Found Ollama models: %1").arg(models.join(", ")))
            } else {
                root.showPassiveNotification(qsTr("Connected to Ollama, but no models installed."))
            }
        }
    }

    bodyContent: [
        TabBar {
            id: settingsTabBar
            Layout.fillWidth: true
            currentIndex: dialog.activeTab
            onCurrentIndexChanged: dialog.activeTab = currentIndex

            TabButton {
                text: qsTr("General")
                icon.source: FinlyTheme.icon("configure")
            }
            TabButton {
                text: qsTr("AI Assistant")
                icon.source: FinlyTheme.icon("quickopen")
            }
            TabButton {
                text: qsTr("Reminders")
                icon.source: FinlyTheme.icon("notifications")
            }
        },

        // General Tab
        GridLayout {
            visible: dialog.activeTab === 0
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Theme:") }
            RowLayout {
                spacing: FinlyTheme.smallSpacing
                Repeater {
                    model: [
                        { id: "light", label: qsTr("Light") },
                        { id: "dark", label: qsTr("Dark") },
                        { id: "auto", label: qsTr("Auto") }
                    ]
                    delegate: Button {
                        required property var modelData
                        text: modelData.label
                        checkable: true
                        checked: dialog.selectedTheme === modelData.id
                        onClicked: dialog.selectedTheme = modelData.id
                    }
                }
            }

            Label { text: qsTr("Your Name:") }
            TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("Enter your name...")
            }

            Label { text: qsTr("Country & Currency:") }
            AppComboBox {
                id: countryCombo
                Layout.fillWidth: true
                model: SettingsMgr.countries
                textRole: "country"
                valueRole: "country"
            }

            Label {
                visible: TraySvc.available
                text: qsTr("System Tray:")
            }
            Switch {
                id: traySwitch
                visible: TraySvc.available
                text: qsTr("Minimize to system tray when closing window")
            }

            Label { text: qsTr("Data Backup:") }
            RowLayout {
                spacing: FinlyTheme.smallSpacing
                Button {
                    text: qsTr("Export Backup...")
                    icon.source: FinlyTheme.icon("document-export")
                    onClicked: backupSaveDialog.open()
                }
                Button {
                    text: qsTr("Restore Backup...")
                    icon.source: FinlyTheme.icon("document-import")
                    onClicked: backupRestoreDialog.open()
                }
            }
        },

        FileDialog {
            id: backupSaveDialog
            title: qsTr("Export Finly Database Backup")
            fileMode: FileDialog.SaveFile
            nameFilters: [qsTr("Finly Backup (*.db)"), qsTr("All Files (*)")]
            onAccepted: {
                if (DbMgr.backupDatabase(selectedFile.toString())) {
                    root.showPassiveNotification(qsTr("Backup saved successfully"))
                } else {
                    root.showPassiveNotification(qsTr("Backup failed"))
                }
            }
        },

        FileDialog {
            id: backupRestoreDialog
            title: qsTr("Restore Finly Database Backup")
            fileMode: FileDialog.OpenFile
            nameFilters: [qsTr("Finly Backup (*.db)"), qsTr("All Files (*)")]
            onAccepted: {
                if (DbMgr.restoreDatabase(selectedFile.toString())) {
                    root.showPassiveNotification(qsTr("Backup restored successfully"))
                    dialog.close()
                } else {
                    root.showPassiveNotification(qsTr("Invalid or unreadable backup file"))
                }
            }
        },

        // AI Assistant Tab
        ColumnLayout {
            visible: dialog.activeTab === 1
            Layout.fillWidth: true
            spacing: FinlyTheme.mediumSpacing

            Switch {
                id: aiEnabledSwitch
                text: qsTr("Enable AI Features (Ask Finly, Digest, Smart Parse)")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: FinlyTheme.smallSpacing
                Repeater {
                    model: [
                        { id: "ollama", label: qsTr("Local Ollama") },
                        { id: "gemini", label: qsTr("Google Gemini") },
                        { id: "openai", label: qsTr("OpenAI") },
                        { id: "anthropic", label: qsTr("Anthropic") }
                    ]
                    delegate: Button {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label
                        checkable: true
                        checked: dialog.selectedProvider === modelData.id
                        onClicked: dialog.selectedProvider = modelData.id
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: FinlyTheme.mediumSpacing
                rowSpacing: FinlyTheme.mediumSpacing

                Label { visible: dialog.selectedProvider === "ollama"; text: qsTr("Ollama Endpoint:") }
                TextField { id: ollamaEndpointField; visible: dialog.selectedProvider === "ollama"; Layout.fillWidth: true }
                Label { visible: dialog.selectedProvider === "ollama"; text: qsTr("Ollama Model:") }
                TextField { id: ollamaModelField; visible: dialog.selectedProvider === "ollama"; Layout.fillWidth: true }

                Label { visible: dialog.selectedProvider === "gemini"; text: qsTr("Gemini API Key:") }
                TextField { id: geminiKeyField; visible: dialog.selectedProvider === "gemini"; echoMode: dialog.showApiKey ? TextInput.Normal : TextInput.Password; Layout.fillWidth: true }
                Label { visible: dialog.selectedProvider === "gemini"; text: qsTr("Gemini Model:") }
                TextField { id: geminiModelField; visible: dialog.selectedProvider === "gemini"; Layout.fillWidth: true }

                Label { visible: dialog.selectedProvider === "openai"; text: qsTr("OpenAI API Key:") }
                TextField { id: openaiKeyField; visible: dialog.selectedProvider === "openai"; echoMode: dialog.showApiKey ? TextInput.Normal : TextInput.Password; Layout.fillWidth: true }
                Label { visible: dialog.selectedProvider === "openai"; text: qsTr("OpenAI Model:") }
                TextField { id: openaiModelField; visible: dialog.selectedProvider === "openai"; Layout.fillWidth: true }

                Label { visible: dialog.selectedProvider === "anthropic"; text: qsTr("Anthropic API Key:") }
                TextField { id: anthropicKeyField; visible: dialog.selectedProvider === "anthropic"; echoMode: dialog.showApiKey ? TextInput.Normal : TextInput.Password; Layout.fillWidth: true }
                Label { visible: dialog.selectedProvider === "anthropic"; text: qsTr("Anthropic Model:") }
                TextField { id: anthropicModelField; visible: dialog.selectedProvider === "anthropic"; Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                CheckBox {
                    visible: dialog.selectedProvider !== "ollama"
                    text: qsTr("Show API Key")
                    checked: dialog.showApiKey
                    onToggled: dialog.showApiKey = checked
                }
                Button {
                    visible: dialog.selectedProvider === "ollama"
                    text: qsTr("Detect Models")
                    icon.source: FinlyTheme.icon("view-refresh")
                    onClicked: AiSvc.detectOllamaModels(ollamaEndpointField.text)
                }
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Test Connection")
                    icon.source: FinlyTheme.icon("network-connect")
                    onClicked: AiSvc.testConnection({
                        provider: dialog.selectedProvider,
                        ollamaEndpoint: ollamaEndpointField.text.trim(),
                        ollamaModel: ollamaModelField.text.trim(),
                        geminiApiKey: geminiKeyField.text.trim(),
                        geminiModel: geminiModelField.text.trim(),
                        openaiApiKey: openaiKeyField.text.trim(),
                        openaiModel: openaiModelField.text.trim(),
                        anthropicApiKey: anthropicKeyField.text.trim(),
                        anthropicModel: anthropicModelField.text.trim()
                    })
                }
            }

            Label {
                visible: dialog.selectedProvider !== "ollama"
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.pixelSize: 11
                opacity: 0.7
                text: SettingsMgr.usingSecureKeyring
                    ? qsTr("API keys are stored securely in your system keyring.")
                    : qsTr("System keyring unavailable — API keys are stored locally in finly.db (owner-only permissions).")
            }
        },

        // Reminders Tab
        ColumnLayout {
            visible: dialog.activeTab === 2
            Layout.fillWidth: true
            spacing: FinlyTheme.mediumSpacing

            Switch {
                id: reminderEnabledSwitch
                text: qsTr("Enable Reminder Notifications")
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: FinlyTheme.mediumSpacing
                rowSpacing: FinlyTheme.mediumSpacing

                Label { text: qsTr("Notification Title:") }
                TextField {
                    id: reminderTitleField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Finly Reminder")
                }

                Label { text: qsTr("Message:") }
                TextField {
                    id: reminderMessageField
                    Layout.fillWidth: true
                    placeholderText: qsTr("Time to log today's expenses and review your budgets!")
                }
            }

            AppCard {
                Layout.fillWidth: true
                contentItem: RowLayout {
                    spacing: FinlyTheme.smallSpacing
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label {
                            text: qsTr("Repeat Schedule")
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            text: ReminderSvc.scheduleSummary
                            font.pixelSize: 11
                            opacity: 0.75
                            wrapMode: Text.WordWrap
                        }
                    }
                    Button {
                        text: qsTr("Configure...")
                        icon.source: FinlyTheme.icon("view-calendar")
                        onClicked: {
                            reminderScheduleDialog.loadFromConfig(dialog.pendingReminderSchedule)
                            reminderScheduleDialog.open()
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Test Native Notification")
                    icon.source: FinlyTheme.icon("notifications")
                    onClicked: {
                        NotifySvc.notify(
                            reminderTitleField.text.trim() || qsTr("Finly Reminder"),
                            reminderMessageField.text.trim() || qsTr("Time to log today's expenses and review your budgets!")
                        )
                    }
                }
            }
        },

        ReminderScheduleDialog {
            id: reminderScheduleDialog
            onScheduleSaved: (sched) => {
                var merged = Object.assign({}, dialog.pendingReminderSchedule, sched, {
                    enabled: reminderEnabledSwitch.checked,
                    title: reminderTitleField.text.trim(),
                    message: reminderMessageField.text.trim()
                })
                dialog.pendingReminderSchedule = merged
                ReminderSvc.saveConfig(merged)
            }
        }
    ]
}
