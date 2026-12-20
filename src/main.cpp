#include <QtGlobal>
#ifdef Q_OS_ANDROID
#include <QGuiApplication>
#else
#include <QApplication>
#endif
#include <QDir>
#include <QIcon>
#include <QLibraryInfo>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QStyleHints>
#include <QUrl>
#include <QtQml>

#ifdef USE_KIRIGAMI
#include <KAboutData>
#include <KLocalizedQmlContext>
#include <KLocalizedString>
#else
#include <QPainter>
#include <QPixmap>
#include <QQuickImageProvider>
#include <QUrlQuery>
#endif

#include "core/DatabaseManager.h"
#include "core/SettingsManager.h"
#include "models/AccountModel.h"
#include "models/BudgetModel.h"
#include "models/CategoryModel.h"
#include "models/LoanModel.h"
#include "models/TransactionModel.h"
#include "services/AiService.h"
#include "services/CsvService.h"
#include "services/NotificationService.h"
#include "services/ReminderService.h"
#include "services/TrayService.h"

#ifndef USE_KIRIGAMI
class FinlyIconProvider : public QQuickImageProvider
{
public:
    FinlyIconProvider()
        : QQuickImageProvider(QQuickImageProvider::Pixmap)
    {
    }

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override
    {
        const QUrl url(id);
        const QString name = url.path();
        const QUrlQuery query(url.query());
        const QColor tintColor = query.hasQueryItem(QStringLiteral("color"))
            ? QColor(query.queryItemValue(QStringLiteral("color")))
            : QColor();

        const QSize targetSize = requestedSize.isValid() && !requestedSize.isEmpty()
            ? requestedSize
            : QSize(22, 22);

        QIcon icon(QStringLiteral(":/icons/breeze/actions/22/") + name + QStringLiteral(".svg"));
        if (icon.isNull()) {
            icon = QIcon::fromTheme(name);
        }

        QPixmap src = icon.pixmap(targetSize);
        if (src.isNull()) {
            if (size) {
                *size = QSize(0, 0);
            }
            return {};
        }

        if (tintColor.isValid()) {
            QPixmap tinted(src.size());
            tinted.setDevicePixelRatio(src.devicePixelRatio());
            tinted.fill(Qt::transparent);
            QPainter painter(&tinted);
            painter.drawPixmap(0, 0, src);
            painter.setCompositionMode(QPainter::CompositionMode_SourceIn);
            painter.fillRect(tinted.rect(), tintColor);
            painter.end();
            src = tinted;
        }

        if (size) {
            *size = src.size();
        }
        return src;
    }
};
#endif

int main(int argc, char *argv[])
{
#ifdef Q_OS_ANDROID
    QGuiApplication app(argc, argv);
#else
    QApplication app(argc, argv);
#endif

#ifdef USE_KIRIGAMI
    KLocalizedString::setApplicationDomain("finly");

    KAboutData aboutData(
        QStringLiteral("finly"),
        i18n("Finly"),
        QStringLiteral(FINLY_VERSION),
        i18n("Local-first personal finance manager"),
        KAboutLicense::MIT,
        i18n("© 2026 Finly Contributors")
    );
    aboutData.setOrganizationDomain("kumar.com");
    aboutData.setDesktopFileName(QStringLiteral("com.kumar.finly"));
    KAboutData::setApplicationData(aboutData);
#else
    QCoreApplication::setApplicationName(QStringLiteral("finly"));
    QCoreApplication::setApplicationVersion(QStringLiteral(FINLY_VERSION));
    QCoreApplication::setOrganizationDomain(QStringLiteral("kumar.com"));
    QGuiApplication::setDesktopFileName(QStringLiteral("com.kumar.finly"));
#endif

    QIcon appIcon = QIcon::fromTheme(QStringLiteral("com.kumar.finly"));
    if (appIcon.isNull() || appIcon.pixmap(32, 32).isNull()) {
        appIcon = QIcon(QStringLiteral(":/icons/com.kumar.finly.svg"));
    }
#ifdef Q_OS_ANDROID
    QIcon::setThemeSearchPaths({QStringLiteral(":/icons")});
    QIcon::setThemeName(QStringLiteral("breeze"));
    QGuiApplication::setWindowIcon(appIcon);
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) {
        QQuickStyle::setStyle(QStringLiteral("Material"));
    }
#else
    QApplication::setWindowIcon(appIcon);
#ifdef USE_KIRIGAMI
    QApplication::setStyle(QStringLiteral("breeze"));
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) {
        QQuickStyle::setStyle(QStringLiteral("org.kde.desktop"));
    }
#else
    QIcon::setThemeSearchPaths(QIcon::themeSearchPaths() << QStringLiteral(":/icons"));
    if (QIcon::fallbackThemeName().isEmpty()) {
        QIcon::setFallbackThemeName(QStringLiteral("breeze"));
    }
#endif
#endif


    Finly::DatabaseManager db;
    if (!db.initialize()) {
        qFatal("Failed to initialize Finly SQLite database: %s", qPrintable(db.lastError()));
    }

    Finly::SettingsManager settingsMgr(&db);
    settingsMgr.load();

#if QT_VERSION >= QT_VERSION_CHECK(6, 8, 0)
    auto applyColorScheme = [&settingsMgr]() {
        const QString mode = settingsMgr.theme();
        if (mode == QStringLiteral("dark")) {
            QGuiApplication::styleHints()->setColorScheme(Qt::ColorScheme::Dark);
        } else if (mode == QStringLiteral("light")) {
            QGuiApplication::styleHints()->setColorScheme(Qt::ColorScheme::Light);
        } else {
            QGuiApplication::styleHints()->setColorScheme(Qt::ColorScheme::Unknown);
        }
    };
    applyColorScheme();
    QObject::connect(&settingsMgr, &Finly::SettingsManager::themeChanged, &app, applyColorScheme);
#endif

    Finly::AccountModel accountModel(&db);
    accountModel.refresh();

    Finly::TransactionModel transactionModel(&db, &accountModel);
    transactionModel.refresh();

    Finly::TransactionFilterProxyModel transactionFilter;
    transactionFilter.setSourceModel(&transactionModel);

    Finly::BudgetModel budgetModel(&db, &transactionModel);
    budgetModel.load();

    Finly::CategoryModel categoryModel(&db, &transactionModel);
    categoryModel.load();

    QObject::connect(&categoryModel, &Finly::CategoryModel::categoryRenamed,
                     &budgetModel, &Finly::BudgetModel::onCategoryRenamed);
    QObject::connect(&categoryModel, &Finly::CategoryModel::categoryDeleted,
                     &budgetModel, &Finly::BudgetModel::onCategoryDeleted);
    QObject::connect(&categoryModel, &Finly::CategoryModel::categoryRenamed,
                     &transactionFilter, &Finly::TransactionFilterProxyModel::onCategoryRenamed);
    QObject::connect(&categoryModel, &Finly::CategoryModel::categoryDeleted,
                     &transactionFilter, &Finly::TransactionFilterProxyModel::onCategoryDeleted);

    Finly::LoanModel loanModel(&db, &transactionModel);
    loanModel.load();

    Finly::CsvService csvService;
    Finly::NotificationService notificationService;
    Finly::ReminderService reminderService(&db, &notificationService);
    reminderService.load();
    Finly::TrayService trayService;
#if !defined(Q_OS_ANDROID) && !defined(USE_KIRIGAMI)
    QObject::connect(&notificationService, &Finly::NotificationService::notificationRequested,
                     &trayService, &Finly::TrayService::showMessage);
#endif
#ifndef Q_OS_ANDROID
    if (trayService.isAvailable()) {
        QApplication::setQuitOnLastWindowClosed(false);
    }
#endif
    Finly::AiService aiService(&settingsMgr, &accountModel, &transactionModel, &budgetModel, &categoryModel, &loanModel, &notificationService);

    QObject::connect(&db, &Finly::DatabaseManager::databaseRestored, &app, [&]() {
        settingsMgr.load();
        accountModel.refresh();
        transactionModel.refresh();
        budgetModel.load();
        categoryModel.load();
        loanModel.load();
        reminderService.load();
    });

    QQmlApplicationEngine engine;
#ifdef USE_KIRIGAMI
    KLocalization::setupLocalizedContext(&engine);
#else
    engine.addImageProvider(QStringLiteral("finlyicon"), new FinlyIconProvider());
#endif
    engine.rootContext()->setContextProperty(QStringLiteral("DbMgr"), &db);
    engine.rootContext()->setContextProperty(QStringLiteral("SettingsMgr"), &settingsMgr);
    engine.rootContext()->setContextProperty(QStringLiteral("Accounts"), &accountModel);
    engine.rootContext()->setContextProperty(QStringLiteral("Transactions"), &transactionModel);
    engine.rootContext()->setContextProperty(QStringLiteral("TransactionFilter"), &transactionFilter);
    engine.rootContext()->setContextProperty(QStringLiteral("Budgets"), &budgetModel);
    engine.rootContext()->setContextProperty(QStringLiteral("Categories"), &categoryModel);
    engine.rootContext()->setContextProperty(QStringLiteral("Loans"), &loanModel);
    engine.rootContext()->setContextProperty(QStringLiteral("CsvSvc"), &csvService);
    engine.rootContext()->setContextProperty(QStringLiteral("NotifySvc"), &notificationService);
    engine.rootContext()->setContextProperty(QStringLiteral("ReminderSvc"), &reminderService);
    engine.rootContext()->setContextProperty(QStringLiteral("TraySvc"), &trayService);
    engine.rootContext()->setContextProperty(QStringLiteral("AiSvc"), &aiService);
    engine.loadFromModule("com.kumar.finly", "Main");

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    return app.exec();
}
