import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

ColumnLayout {
    id: sidebar

    property string activeView: "dashboard"
    property string activeFilter: "all"
    property bool isModal: false

    signal closeRequested()
    signal selectView(string view)
    signal selectFilter(string filterId)
    signal openAddTransaction()
    signal openAddAccount()
    signal openSettings()
    signal openAskFinly()
    signal requestEditAccount(var accountData)
    signal requestDeleteAccount(string accountId, string accountName)

    spacing: FinlyTheme.smallSpacing

    // Brand Header
    RowLayout {
        Layout.fillWidth: true
        Layout.margins: FinlyTheme.largeSpacing
        Layout.topMargin: Qt.platform.os === "android" ? FinlyTheme.largeSpacing * 2 : FinlyTheme.largeSpacing
        Layout.bottomMargin: FinlyTheme.smallSpacing
        spacing: FinlyTheme.smallSpacing

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: 10
            color: FinlyTheme.highlightColor

            Label {
                anchors.centerIn: parent
                text: SettingsMgr.userName.length > 0 ? SettingsMgr.userName.charAt(0).toUpperCase() : "F"
                color: FinlyTheme.highlightedTextColor
                font.bold: true
                font.pixelSize: 14
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Label {
                Layout.fillWidth: true
                text: SettingsMgr.userName.length > 0 ? qsTr("%1's Finly").arg(SettingsMgr.userName) : qsTr("Finly")
                font.bold: true
                font.pixelSize: 13
                elide: Text.ElideRight
            }

            Label {
                text: qsTr("Personal Finance")
                font.pixelSize: 11
                opacity: 0.65
            }
        }

        Rectangle {
            implicitWidth: syncRow.implicitWidth + 12
            implicitHeight: 20
            radius: 10
            color: Qt.rgba(FinlyTheme.positiveTextColor.r, FinlyTheme.positiveTextColor.g, FinlyTheme.positiveTextColor.b, 0.14)

            RowLayout {
                id: syncRow
                anchors.centerIn: parent
                spacing: 4

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: FinlyTheme.positiveTextColor
                }

                Label {
                    text: qsTr("Sync")
                    font.pixelSize: 10
                    font.bold: true
                    color: FinlyTheme.positiveTextColor
                }
            }
        }
    }

    // Primary CTA: New Transaction
    Button {
        Layout.fillWidth: true
        Layout.leftMargin: FinlyTheme.largeSpacing
        Layout.rightMargin: FinlyTheme.largeSpacing
        text: qsTr("New Transaction")
        icon.source: FinlyTheme.icon("list-add")
        highlighted: true
        onClicked: {
            if (sidebar.isModal) sidebar.closeRequested()
            sidebar.openAddTransaction()
        }
    }

    // Conditional Ask Finly AI CTA
    Button {
        visible: SettingsMgr.aiEnabled
        Layout.fillWidth: true
        Layout.leftMargin: FinlyTheme.largeSpacing
        Layout.rightMargin: FinlyTheme.largeSpacing
        text: qsTr("Ask Finly AI")
        icon.source: FinlyTheme.icon("quickopen")
        onClicked: {
            if (sidebar.isModal) sidebar.closeRequested()
            sidebar.openAskFinly()
        }
    }

    AppSeparator {
        Layout.topMargin: FinlyTheme.smallSpacing
    }

    // Scrollable Navigation Body
    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: parent.width
            spacing: 2

            // Overview Section
            Label {
                text: qsTr("OVERVIEW")
                font.pixelSize: 10
                font.bold: true
                opacity: 0.55
                Layout.leftMargin: FinlyTheme.largeSpacing
                Layout.topMargin: FinlyTheme.smallSpacing
                Layout.bottomMargin: 2
            }

            Repeater {
                model: [
                    { id: "dashboard", label: qsTr("Dashboard"), icon: "dashboard-show" },
                    { id: "budgets", label: qsTr("Budgets"), icon: "office-chart-pie" },
                    { id: "categories", label: qsTr("Categories"), icon: "tag" },
                    { id: "loans", label: qsTr("Loans and Debts"), icon: "wallet-open" }
                ]

                delegate: ItemDelegate {
                    id: navDelegate
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: FinlyTheme.smallSpacing
                    Layout.rightMargin: FinlyTheme.smallSpacing
                    highlighted: sidebar.activeView === modelData.id
                    onClicked: {
                        if (sidebar.isModal) sidebar.closeRequested()
                        sidebar.selectView(modelData.id)
                    }

                    contentItem: RowLayout {
                        spacing: FinlyTheme.smallSpacing

                        AppIcon {
                            iconName: modelData.icon
                            color: navDelegate.highlighted ? FinlyTheme.highlightedTextColor : FinlyTheme.textColor
                        }

                        Label {
                            Layout.fillWidth: true
                            text: modelData.label
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // Transactions / Smart Filters Section
            Label {
                text: qsTr("TRANSACTIONS")
                font.pixelSize: 10
                font.bold: true
                opacity: 0.55
                Layout.leftMargin: FinlyTheme.largeSpacing
                Layout.topMargin: FinlyTheme.largeSpacing
                Layout.bottomMargin: 2
            }

            Repeater {
                model: [
                    { id: "all", label: qsTr("All Transactions"), icon: "view-list-details", badge: 0 },
                    { id: "pending", label: qsTr("Pending"), icon: "chronometer", badge: Transactions.pendingCount },
                    { id: "cleared", label: qsTr("Cleared"), icon: "checkmark", badge: 0 },
                    { id: "flagged", label: qsTr("Flagged"), icon: "flag", badge: Transactions.flaggedCount }
                ]

                delegate: ItemDelegate {
                    id: filterDelegate
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: FinlyTheme.smallSpacing
                    Layout.rightMargin: FinlyTheme.smallSpacing
                    highlighted: sidebar.activeView === "transactions" && sidebar.activeFilter === modelData.id
                    onClicked: {
                        if (sidebar.isModal) sidebar.closeRequested()
                        sidebar.selectFilter(modelData.id)
                    }

                    contentItem: RowLayout {
                        spacing: FinlyTheme.smallSpacing

                        AppIcon {
                            iconName: modelData.icon
                            color: filterDelegate.highlighted ? FinlyTheme.highlightedTextColor : FinlyTheme.textColor
                        }

                        Label {
                            Layout.fillWidth: true
                            text: modelData.label
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            visible: modelData.badge > 0
                            implicitWidth: badgeLbl.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: modelData.id === "flagged"
                                ? Qt.rgba(FinlyTheme.neutralTextColor.r, FinlyTheme.neutralTextColor.g, FinlyTheme.neutralTextColor.b, 0.2)
                                : Qt.rgba(FinlyTheme.highlightColor.r, FinlyTheme.highlightColor.g, FinlyTheme.highlightColor.b, 0.2)

                            Label {
                                id: badgeLbl
                                anchors.centerIn: parent
                                text: modelData.badge
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }
                    }
                }
            }

            // Accounts Section
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: FinlyTheme.largeSpacing
                Layout.rightMargin: FinlyTheme.largeSpacing
                Layout.topMargin: FinlyTheme.largeSpacing
                Layout.bottomMargin: 2

                Label {
                    Layout.fillWidth: true
                    text: qsTr("ACCOUNTS")
                    font.pixelSize: 10
                    font.bold: true
                    opacity: 0.55
                }

                ToolButton {
                    text: qsTr("+ Add")
                    font.pixelSize: 11
                    onClicked: {
                        if (sidebar.isModal) sidebar.closeRequested()
                        sidebar.openAddAccount()
                    }
                }
            }

            Label {
                visible: Accounts.count === 0
                Layout.fillWidth: true
                Layout.leftMargin: FinlyTheme.largeSpacing
                Layout.rightMargin: FinlyTheme.largeSpacing
                Layout.topMargin: FinlyTheme.smallSpacing
                text: qsTr("No accounts yet. Click + Add to create one.")
                font.pixelSize: 11
                opacity: 0.6
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: Accounts

                delegate: ItemDelegate {
                    id: accDelegate
                    required property string accountId
                    required property string name
                    required property string accountType
                    required property double balance

                    Layout.fillWidth: true
                    Layout.leftMargin: FinlyTheme.smallSpacing
                    Layout.rightMargin: FinlyTheme.smallSpacing
                    hoverEnabled: true
                    highlighted: sidebar.activeView === "transactions" && sidebar.activeFilter === ("account:" + name)
                    onClicked: {
                        if (sidebar.isModal) sidebar.closeRequested()
                        sidebar.selectFilter("account:" + name)
                    }

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: accContextMenu.popup()
                    }

                    Menu {
                        id: accContextMenu

                        MenuItem {
                            text: qsTr("Edit Account")
                            icon.source: FinlyTheme.icon("document-edit")
                            onTriggered: sidebar.requestEditAccount({
                                accountId: accDelegate.accountId,
                                name: accDelegate.name,
                                accountType: accDelegate.accountType,
                                balance: accDelegate.balance
                            })
                        }

                        MenuItem {
                            text: qsTr("Delete Account")
                            icon.source: FinlyTheme.icon("edit-delete")
                            onTriggered: sidebar.requestDeleteAccount(accDelegate.accountId, accDelegate.name)
                        }
                    }

                    contentItem: RowLayout {
                        spacing: FinlyTheme.smallSpacing

                        AppIcon {
                            color: accDelegate.highlighted ? FinlyTheme.highlightedTextColor : FinlyTheme.textColor
                            iconName: {
                                switch (accDelegate.accountType) {
                                case "credit": return "view-financial-account-liability"
                                case "savings": return "view-financial-account-savings"
                                case "investment": return "view-financial-account-investment"
                                case "loan": return "view-financial-account-loan"
                                default: return "view-bank"
                                }
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: accDelegate.name
                            elide: Text.ElideRight
                        }

                        Label {
                            text: (accDelegate.balance < 0 ? "-" : "") + SettingsMgr.currencySymbol + Math.abs(accDelegate.balance).toFixed(2)
                            font.pixelSize: 11
                            font.bold: true
                            color: accDelegate.balance < 0 ? FinlyTheme.negativeTextColor : FinlyTheme.textColor
                        }

                        ToolButton {
                            visible: accDelegate.hovered
                            icon.source: FinlyTheme.icon("edit-delete")
                            display: AbstractButton.IconOnly
                            ToolTip.visible: hovered
                            ToolTip.text: qsTr("Delete Account")
                            onClicked: sidebar.requestDeleteAccount(accDelegate.accountId, accDelegate.name)
                        }
                    }
                }
            }
        }
    }

    AppSeparator {}

    ItemDelegate {
        Layout.fillWidth: true
        Layout.margins: FinlyTheme.smallSpacing
        onClicked: {
            if (sidebar.isModal) sidebar.closeRequested()
            sidebar.openSettings()
        }

        contentItem: RowLayout {
            spacing: FinlyTheme.smallSpacing

            Label {
                Layout.fillWidth: true
                text: qsTr("Settings")
                elide: Text.ElideRight
            }

            AppIcon {
                iconName: "configure"
            }
        }
    }
}
