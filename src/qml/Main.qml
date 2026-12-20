import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "components"
import "pages"
import "dialogs"

ApplicationWindow {
    id: root

    property string activeView: "dashboard"
    property string activeFilter: "all"
    property string pendingDeleteAccountId: ""
    property string pendingDeleteAccountName: ""
    readonly property bool isWidescreen: root.width >= FinlyTheme.gridUnit * 45

    title: SettingsMgr.userName.length > 0 ? qsTr("%1's Finly").arg(SettingsMgr.userName) : qsTr("Finly")
    width: SettingsMgr.windowWidth
    height: SettingsMgr.windowHeight
    minimumWidth: 360
    minimumHeight: 600
    visible: true

    Timer {
        id: saveGeometryTimer
        interval: 400
        onTriggered: {
            if (Qt.platform.os !== "android" && root.width >= 360 && root.height >= 600) {
                SettingsMgr.saveWindowGeometry(root.width, root.height)
            }
        }
    }

    onWidthChanged: if (Qt.platform.os !== "android") saveGeometryTimer.restart()
    onHeightChanged: if (Qt.platform.os !== "android") saveGeometryTimer.restart()

    Component.onCompleted: {
        if (!SettingsMgr.hasProfile) {
            onboardingDialog.open()
        }
    }

    onClosing: (close) => {
        if (Qt.platform.os !== "android") {
            SettingsMgr.saveWindowGeometry(root.width, root.height)
        }
        if (SettingsMgr.minimizeToTray && TraySvc.available) {
            close.accepted = false
            root.hide()
        } else {
            Qt.quit()
        }
    }

    Connections {
        target: TraySvc
        function onShowWindowRequested() {
            root.show()
            root.raise()
            root.requestActivate()
        }
        function onToggleWindowRequested() {
            if (root.visible) {
                root.hide()
            } else {
                root.show()
                root.raise()
                root.requestActivate()
            }
        }
    }

    function toggleSidebar() {
        if (!root.isWidescreen) {
            if (mobileDrawer.opened) {
                mobileDrawer.close()
            } else {
                mobileDrawer.open()
            }
        }
    }

    function showPassiveNotification(message) {
        toastLabel.text = message
        toastPopup.open()
        toastTimer.restart()
    }

    function formatMoney(amount) {
        var sym = SettingsMgr.currencySymbol || "$"
        var absVal = Math.abs(amount).toLocaleString(Qt.locale(), 'f', 2)
        return (amount < 0 ? "-" : "") + sym + absVal
    }

    function navigateToView(viewName) {
        if (root.activeView === viewName && contentStack.depth > 0) {
            return
        }
        root.activeView = viewName
        switch (viewName) {
        case "dashboard":
            contentStack.replace(dashboardPageComponent)
            break
        case "transactions":
            contentStack.replace(transactionsPageComponent)
            break
        case "budgets":
            contentStack.replace(budgetsPageComponent)
            break
        case "categories":
            contentStack.replace(categoriesPageComponent)
            break
        case "loans":
            contentStack.replace(loansPageComponent)
            break
        }
    }

    function navigateToTransactions(filterId) {
        root.activeFilter = filterId || "all"
        TransactionFilter.activeFilter = root.activeFilter
        navigateToView("transactions")
    }

    function openNewTransaction() {
        transactionDialog.editingTransaction = null
        transactionDialog.open()
    }

    function openEditTransactionDialog(txData) {
        transactionDialog.editingTransaction = txData
        transactionDialog.open()
    }

    function openAskFinlyDrawer(prompt, attached) {
        if (!SettingsMgr.aiEnabled) {
            return
        }
        askFinlyDrawer.initialPrompt = prompt || ""
        askFinlyDrawer.attachedTransactions = attached || []
        askFinlyDrawer.open()
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Docked Sidebar on Widescreen
        Rectangle {
            visible: root.isWidescreen
            Layout.preferredWidth: 264
            Layout.fillHeight: true
            color: FinlyTheme.cardColor

            GlobalSidebar {
                anchors.fill: parent
                isModal: false
                activeView: root.activeView
                activeFilter: root.activeFilter

                onSelectView: (view) => root.navigateToView(view)
                onSelectFilter: (filterId) => root.navigateToTransactions(filterId)
                onOpenAddTransaction: root.openNewTransaction()
                onOpenAddAccount: {
                    accountDialog.editingAccount = null
                    accountDialog.open()
                }
                onOpenSettings: {
                    settingsDialog.activeTab = 0
                    settingsDialog.open()
                }
                onOpenAskFinly: root.openAskFinlyDrawer("", [])
                onRequestEditAccount: (accountData) => {
                    accountDialog.editingAccount = accountData
                    accountDialog.open()
                }
                onRequestDeleteAccount: (accountId, accountName) => {
                    root.pendingDeleteAccountId = accountId
                    root.pendingDeleteAccountName = accountName
                    deleteAccountPrompt.open()
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: FinlyTheme.borderColor
            }
        }

        // Main Content Area
        StackView {
            id: contentStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            initialItem: dashboardPageComponent
        }
    }

    // Mobile / Narrow Screen Sidebar Drawer
    Drawer {
        id: mobileDrawer
        edge: Qt.LeftEdge
        modal: true
        width: Math.min(264, root.width * 0.82)
        height: root.height
        padding: 0

        GlobalSidebar {
            anchors.fill: parent
            isModal: true
            activeView: root.activeView
            activeFilter: root.activeFilter

            onCloseRequested: mobileDrawer.close()
            onSelectView: (view) => root.navigateToView(view)
            onSelectFilter: (filterId) => root.navigateToTransactions(filterId)
            onOpenAddTransaction: root.openNewTransaction()
            onOpenAddAccount: {
                accountDialog.editingAccount = null
                accountDialog.open()
            }
            onOpenSettings: {
                settingsDialog.activeTab = 0
                settingsDialog.open()
            }
            onOpenAskFinly: root.openAskFinlyDrawer("", [])
            onRequestEditAccount: (accountData) => {
                accountDialog.editingAccount = accountData
                accountDialog.open()
            }
            onRequestDeleteAccount: (accountId, accountName) => {
                root.pendingDeleteAccountId = accountId
                root.pendingDeleteAccountName = accountName
                deleteAccountPrompt.open()
            }
        }
    }

    AskFinlyDrawer {
        id: askFinlyDrawer
        onOpenAiSettings: {
            settingsDialog.activeTab = 1
            settingsDialog.open()
        }
    }

    FileDialog {
        id: csvExportDialog
        title: qsTr("Export Transactions to CSV")
        fileMode: FileDialog.SaveFile
        nameFilters: [qsTr("CSV Files (*.csv)")]
        onAccepted: {
            var saved = CsvSvc.exportTransactionsToCsv(TransactionFilter, selectedFile.toString())
            if (saved && saved.length > 0) {
                root.showPassiveNotification(qsTr("Exported to %1").arg(saved))
            }
        }
    }

    Popup {
        id: toastPopup
        anchors.centerIn: Overlay.overlay
        y: root.height - height - 24
        padding: FinlyTheme.mediumSpacing

        background: Rectangle {
            radius: 6
            color: FinlyTheme.textColor
            opacity: 0.9
        }

        contentItem: Label {
            id: toastLabel
            color: FinlyTheme.cardColor
        }

        Timer {
            id: toastTimer
            interval: 3000
            onTriggered: toastPopup.close()
        }
    }

    Connections {
        target: Categories
        function onCategoryRenamed(oldName, newName, newColor) {
            if (root.activeFilter === "category:" + oldName) {
                root.activeFilter = "category:" + newName
            }
        }
        function onCategoryDeleted(oldName, reassignedTo) {
            if (root.activeFilter === "category:" + oldName) {
                root.activeFilter = reassignedTo.length > 0 ? ("category:" + reassignedTo) : "all"
            }
        }
    }

    // --- Dialogs ---
    OnboardingDialog { id: onboardingDialog }
    AccountDialog {
        id: accountDialog
        onAccountRenamed: (oldName, newName) => {
            if (root.activeFilter === "account:" + oldName) {
                root.activeFilter = "account:" + newName
                TransactionFilter.activeFilter = "account:" + newName
            }
            if (TransactionFilter.filterAccount === oldName) {
                TransactionFilter.filterAccount = newName
            }
        }
    }
    TransactionDialog { id: transactionDialog }
    BudgetDialog { id: budgetDialog }
    CategoryDialog { id: categoryDialog }
    DeleteCategoryDialog { id: deleteCategoryDialog }
    LoanDialog { id: loanDialog }
    LoanPaymentDialog { id: loanPaymentDialog }
    SettingsDialog { id: settingsDialog }
    ImportCsvDialog { id: importCsvDialog }

    AppDialog {
        id: deleteAccountPrompt
        title: qsTr("Delete Account")
        preferredWidth: 380
        standardButtons: Dialog.Ok | Dialog.Cancel

        bodyContent: [
            Label {
                Layout.fillWidth: true
                text: qsTr("Are you sure you want to delete \"%1\"?").arg(root.pendingDeleteAccountName)
                wrapMode: Text.WordWrap
            }
        ]

        onAccepted: {
            Accounts.deleteAccount(root.pendingDeleteAccountId)
            if (root.activeFilter === "account:" + root.pendingDeleteAccountName) {
                root.navigateToTransactions("all")
            }
        }
    }

    // --- Pages ---
    Component {
        id: dashboardPageComponent
        DashboardPage {
            onNavigateToTransactions: (filterId) => root.navigateToTransactions(filterId)
            onOpenAddTransaction: root.openNewTransaction()
            onOpenAddAccount: {
                accountDialog.editingAccount = null
                accountDialog.open()
            }
            onOpenAskFinly: (prompt) => root.openAskFinlyDrawer(prompt, [])
            onRequestEditAccount: (accountData) => {
                accountDialog.editingAccount = accountData
                accountDialog.open()
            }
            onRequestDeleteAccount: (accountId, accountName) => {
                root.pendingDeleteAccountId = accountId
                root.pendingDeleteAccountName = accountName
                deleteAccountPrompt.open()
            }
        }
    }

    Component {
        id: transactionsPageComponent
        TransactionsPage {
            onOpenAddTransaction: root.openNewTransaction()
            onOpenEditTransaction: (txData) => root.openEditTransactionDialog(txData)
            onOpenImportCSV: importCsvDialog.open()
            onExportCSV: csvExportDialog.open()
            onOpenAskFinly: (prompt) => root.openAskFinlyDrawer(prompt, [])
        }
    }

    Component {
        id: budgetsPageComponent
        BudgetsPage {
            onOpenAddBudget: {
                budgetDialog.editingBudget = null
                budgetDialog.open()
            }
            onOpenEditBudget: (budgetData) => {
                budgetDialog.editingBudget = budgetData
                budgetDialog.open()
            }
            onNavigateToCategoryTransactions: (catName) => root.navigateToTransactions("category:" + catName)
        }
    }

    Component {
        id: categoriesPageComponent
        CategoriesPage {
            onOpenAddCategory: {
                categoryDialog.editingCategory = null
                categoryDialog.open()
            }
            onOpenEditCategory: (catData) => {
                categoryDialog.editingCategory = catData
                categoryDialog.open()
            }
            onOpenDeleteCategory: (catData) => {
                deleteCategoryDialog.targetCategory = catData
                deleteCategoryDialog.open()
            }
            onNavigateToCategoryTransactions: (catName) => root.navigateToTransactions("category:" + catName)
        }
    }

    Component {
        id: loansPageComponent
        LoansPage {
            onOpenAddLoan: loanDialog.open()
            onOpenRecordPayment: (loanData) => {
                loanPaymentDialog.targetLoan = loanData
                loanPaymentDialog.open()
            }
        }
    }
}
