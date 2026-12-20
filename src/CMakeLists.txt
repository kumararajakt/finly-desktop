qt_add_executable(finly
    main.cpp
    core/DatabaseManager.cpp
    core/SecretStore.cpp
    core/SettingsManager.cpp
    models/AccountModel.cpp
    models/TransactionModel.cpp
    models/BudgetModel.cpp
    models/CategoryModel.cpp
    models/LoanModel.cpp
    services/CsvService.cpp
    services/NotificationService.cpp
    services/ReminderService.cpp
    services/TrayService.cpp
    services/AiService.cpp
)

qt_add_resources(finly "finly_icons"
    PREFIX "/icons"
    BASE "${CMAKE_SOURCE_DIR}"
    FILES
        "${CMAKE_SOURCE_DIR}/com.kumar.finly.svg"
        "${CMAKE_SOURCE_DIR}/menu.svg"
)

if(ANDROID OR NOT USE_KIRIGAMI)
    file(GLOB BUNDLED_ICON_SVGS "${CMAKE_CURRENT_SOURCE_DIR}/android-icons/actions/22/*.svg")
    qt_add_resources(finly "finly_bundled_icons"
        PREFIX "/icons/breeze"
        BASE "${CMAKE_CURRENT_SOURCE_DIR}/android-icons"
        FILES
            "${CMAKE_CURRENT_SOURCE_DIR}/android-icons/index.theme"
            ${BUNDLED_ICON_SVGS}
    )
endif()

target_compile_definitions(finly PRIVATE FINLY_VERSION="${PROJECT_VERSION}")

if(USE_KIRIGAMI)
    target_compile_definitions(finly PRIVATE USE_KIRIGAMI)

    set_source_files_properties(kirigami/Main.qml PROPERTIES QT_RESOURCE_ALIAS Main.qml)
    set_source_files_properties(kirigami/GlobalSidebar.qml PROPERTIES QT_RESOURCE_ALIAS GlobalSidebar.qml)
    set_source_files_properties(kirigami/AskFinlyDrawer.qml PROPERTIES QT_RESOURCE_ALIAS AskFinlyDrawer.qml)
    set_source_files_properties(kirigami/FinlyComboBox.qml PROPERTIES QT_RESOURCE_ALIAS FinlyComboBox.qml)
    set_source_files_properties(kirigami/FinlyDatePicker.qml PROPERTIES QT_RESOURCE_ALIAS FinlyDatePicker.qml)
    set_source_files_properties(kirigami/pages/DashboardPage.qml PROPERTIES QT_RESOURCE_ALIAS DashboardPage.qml)
    set_source_files_properties(kirigami/pages/TransactionsPage.qml PROPERTIES QT_RESOURCE_ALIAS TransactionsPage.qml)
    set_source_files_properties(kirigami/pages/BudgetsPage.qml PROPERTIES QT_RESOURCE_ALIAS BudgetsPage.qml)
    set_source_files_properties(kirigami/pages/CategoriesPage.qml PROPERTIES QT_RESOURCE_ALIAS CategoriesPage.qml)
    set_source_files_properties(kirigami/pages/LoansPage.qml PROPERTIES QT_RESOURCE_ALIAS LoansPage.qml)
    set_source_files_properties(kirigami/dialogs/OnboardingDialog.qml PROPERTIES QT_RESOURCE_ALIAS OnboardingDialog.qml)
    set_source_files_properties(kirigami/dialogs/AccountDialog.qml PROPERTIES QT_RESOURCE_ALIAS AccountDialog.qml)
    set_source_files_properties(kirigami/dialogs/TransactionDialog.qml PROPERTIES QT_RESOURCE_ALIAS TransactionDialog.qml)
    set_source_files_properties(kirigami/dialogs/BudgetDialog.qml PROPERTIES QT_RESOURCE_ALIAS BudgetDialog.qml)
    set_source_files_properties(kirigami/dialogs/CategoryDialog.qml PROPERTIES QT_RESOURCE_ALIAS CategoryDialog.qml)
    set_source_files_properties(kirigami/dialogs/DeleteCategoryDialog.qml PROPERTIES QT_RESOURCE_ALIAS DeleteCategoryDialog.qml)
    set_source_files_properties(kirigami/dialogs/LoanDialog.qml PROPERTIES QT_RESOURCE_ALIAS LoanDialog.qml)
    set_source_files_properties(kirigami/dialogs/LoanPaymentDialog.qml PROPERTIES QT_RESOURCE_ALIAS LoanPaymentDialog.qml)
    set_source_files_properties(kirigami/dialogs/SettingsDialog.qml PROPERTIES QT_RESOURCE_ALIAS SettingsDialog.qml)
    set_source_files_properties(kirigami/dialogs/ReminderScheduleDialog.qml PROPERTIES QT_RESOURCE_ALIAS ReminderScheduleDialog.qml)
    set_source_files_properties(kirigami/dialogs/ImportCsvDialog.qml PROPERTIES QT_RESOURCE_ALIAS ImportCsvDialog.qml)

    set(FINLY_QML_FILES
        kirigami/Main.qml
        kirigami/GlobalSidebar.qml
        kirigami/AskFinlyDrawer.qml
        kirigami/FinlyComboBox.qml
        kirigami/FinlyDatePicker.qml
        kirigami/pages/DashboardPage.qml
        kirigami/pages/TransactionsPage.qml
        kirigami/pages/BudgetsPage.qml
        kirigami/pages/CategoriesPage.qml
        kirigami/pages/LoansPage.qml
        kirigami/dialogs/OnboardingDialog.qml
        kirigami/dialogs/AccountDialog.qml
        kirigami/dialogs/TransactionDialog.qml
        kirigami/dialogs/BudgetDialog.qml
        kirigami/dialogs/CategoryDialog.qml
        kirigami/dialogs/DeleteCategoryDialog.qml
        kirigami/dialogs/LoanDialog.qml
        kirigami/dialogs/LoanPaymentDialog.qml
        kirigami/dialogs/SettingsDialog.qml
        kirigami/dialogs/ReminderScheduleDialog.qml
        kirigami/dialogs/ImportCsvDialog.qml
    )
else()
    set_source_files_properties(qml/components/FinlyTheme.qml PROPERTIES
        QT_QML_SINGLETON_TYPE TRUE
        QT_RESOURCE_ALIAS components/FinlyTheme.qml
    )
    set_source_files_properties(qml/components/AppCard.qml PROPERTIES QT_RESOURCE_ALIAS components/AppCard.qml)
    set_source_files_properties(qml/components/AppComboBox.qml PROPERTIES QT_RESOURCE_ALIAS components/AppComboBox.qml)
    set_source_files_properties(qml/components/AppDatePicker.qml PROPERTIES QT_RESOURCE_ALIAS components/AppDatePicker.qml)
    set_source_files_properties(qml/components/AppIcon.qml PROPERTIES QT_RESOURCE_ALIAS components/AppIcon.qml)
    set_source_files_properties(qml/components/AppSeparator.qml PROPERTIES QT_RESOURCE_ALIAS components/AppSeparator.qml)
    set_source_files_properties(qml/components/AppPage.qml PROPERTIES QT_RESOURCE_ALIAS components/AppPage.qml)
    set_source_files_properties(qml/components/AppDialog.qml PROPERTIES QT_RESOURCE_ALIAS components/AppDialog.qml)
    set_source_files_properties(qml/components/AppSearchField.qml PROPERTIES QT_RESOURCE_ALIAS components/AppSearchField.qml)
    set_source_files_properties(qml/components/AppPlaceholder.qml PROPERTIES QT_RESOURCE_ALIAS components/AppPlaceholder.qml)
    set_source_files_properties(qml/components/AppInlineMessage.qml PROPERTIES QT_RESOURCE_ALIAS components/AppInlineMessage.qml)
    set_source_files_properties(qml/Main.qml PROPERTIES QT_RESOURCE_ALIAS Main.qml)
    set_source_files_properties(qml/GlobalSidebar.qml PROPERTIES QT_RESOURCE_ALIAS GlobalSidebar.qml)
    set_source_files_properties(qml/AskFinlyDrawer.qml PROPERTIES QT_RESOURCE_ALIAS AskFinlyDrawer.qml)
    set_source_files_properties(qml/pages/DashboardPage.qml PROPERTIES QT_RESOURCE_ALIAS pages/DashboardPage.qml)
    set_source_files_properties(qml/pages/TransactionsPage.qml PROPERTIES QT_RESOURCE_ALIAS pages/TransactionsPage.qml)
    set_source_files_properties(qml/pages/BudgetsPage.qml PROPERTIES QT_RESOURCE_ALIAS pages/BudgetsPage.qml)
    set_source_files_properties(qml/pages/CategoriesPage.qml PROPERTIES QT_RESOURCE_ALIAS pages/CategoriesPage.qml)
    set_source_files_properties(qml/pages/LoansPage.qml PROPERTIES QT_RESOURCE_ALIAS pages/LoansPage.qml)
    set_source_files_properties(qml/dialogs/OnboardingDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/OnboardingDialog.qml)
    set_source_files_properties(qml/dialogs/AccountDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/AccountDialog.qml)
    set_source_files_properties(qml/dialogs/TransactionDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/TransactionDialog.qml)
    set_source_files_properties(qml/dialogs/BudgetDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/BudgetDialog.qml)
    set_source_files_properties(qml/dialogs/CategoryDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/CategoryDialog.qml)
    set_source_files_properties(qml/dialogs/DeleteCategoryDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/DeleteCategoryDialog.qml)
    set_source_files_properties(qml/dialogs/LoanDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/LoanDialog.qml)
    set_source_files_properties(qml/dialogs/LoanPaymentDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/LoanPaymentDialog.qml)
    set_source_files_properties(qml/dialogs/SettingsDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/SettingsDialog.qml)
    set_source_files_properties(qml/dialogs/ReminderScheduleDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/ReminderScheduleDialog.qml)
    set_source_files_properties(qml/dialogs/ImportCsvDialog.qml PROPERTIES QT_RESOURCE_ALIAS dialogs/ImportCsvDialog.qml)

    set(FINLY_QML_FILES
        qml/components/FinlyTheme.qml
        qml/components/AppCard.qml
        qml/components/AppComboBox.qml
        qml/components/AppDatePicker.qml
        qml/components/AppIcon.qml
        qml/components/AppSeparator.qml
        qml/components/AppPage.qml
        qml/components/AppDialog.qml
        qml/components/AppSearchField.qml
        qml/components/AppPlaceholder.qml
        qml/components/AppInlineMessage.qml
        qml/Main.qml
        qml/GlobalSidebar.qml
        qml/AskFinlyDrawer.qml
        qml/pages/DashboardPage.qml
        qml/pages/TransactionsPage.qml
        qml/pages/BudgetsPage.qml
        qml/pages/CategoriesPage.qml
        qml/pages/LoansPage.qml
        qml/dialogs/OnboardingDialog.qml
        qml/dialogs/AccountDialog.qml
        qml/dialogs/TransactionDialog.qml
        qml/dialogs/BudgetDialog.qml
        qml/dialogs/CategoryDialog.qml
        qml/dialogs/DeleteCategoryDialog.qml
        qml/dialogs/LoanDialog.qml
        qml/dialogs/LoanPaymentDialog.qml
        qml/dialogs/SettingsDialog.qml
        qml/dialogs/ReminderScheduleDialog.qml
        qml/dialogs/ImportCsvDialog.qml
    )
endif()

qt_add_qml_module(finly
    URI com.kumar.finly
    VERSION 1.0
    QML_FILES ${FINLY_QML_FILES}
)

target_link_libraries(finly PRIVATE
    Qt6::Core
    Qt6::Quick
    Qt6::Qml
    Qt6::QuickControls2
    Qt6::Sql
    Qt6::Network
)

if(USE_KIRIGAMI)
    target_link_libraries(finly PRIVATE
        KF6::Kirigami
        KF6::I18n
        KF6::I18nQml
        KF6::CoreAddons
        KF6::ConfigCore
        KF6::Notifications
    )
endif()

if(NOT ANDROID)
    target_link_libraries(finly PRIVATE Qt6::Widgets)
    if(LIBSECRET_FOUND)
        target_compile_definitions(finly PRIVATE HAVE_LIBSECRET)
        target_link_libraries(finly PRIVATE PkgConfig::LIBSECRET)
    endif()
endif()

if(ANDROID)
    if(USE_KIRIGAMI)
        ecm_add_android_apk(finly
            ANDROID_DIR "${CMAKE_SOURCE_DIR}/android"
            PACKAGE_NAME "com.kumar.finly"
        )
    else()
        set_target_properties(finly PROPERTIES
            QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_SOURCE_DIR}/android"
        )
    endif()
endif()

if(USE_KIRIGAMI)
    install(TARGETS finly ${KDE_INSTALL_TARGETS_DEFAULT_ARGS})
else()
    install(TARGETS finly RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()
