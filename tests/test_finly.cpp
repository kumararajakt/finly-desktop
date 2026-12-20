#include <QTemporaryDir>
#include <QtTest>

#include "core/DatabaseManager.h"
#include "core/SecretStore.h"
#include "core/SettingsManager.h"
#include "models/AccountModel.h"
#include "models/BudgetModel.h"
#include "models/CategoryModel.h"
#include "models/LoanModel.h"
#include "models/TransactionModel.h"
#include "services/CsvService.h"
#include "services/NotificationService.h"
#include "services/ReminderService.h"

using namespace Finly;

class FinlyTests : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void testDatabaseAndAccounts()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        QVERIFY(accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0));
        QVERIFY(accounts.addAccount(QStringLiteral("Visa"), QStringLiteral("credit"), 200.0));
        QCOMPARE(accounts.rowCount(), 2);
        QCOMPARE(accounts.totalAssets(), 1000.0);
        QCOMPARE(accounts.totalLiabilities(), 200.0);
        QCOMPARE(accounts.totalNetWorth(), 800.0);
    }

    void testTransactionsAndTransfers()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        accounts.addAccount(QStringLiteral("Savings"), QStringLiteral("savings"), 500.0);

        TransactionModel txs(&db, &accounts);
        QVERIFY(txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-11-01")},
            {QStringLiteral("payee"), QStringLiteral("Grocery Store")},
            {QStringLiteral("category"), QStringLiteral("Groceries")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -150.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        }));

        QVERIFY(txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-11-02")},
            {QStringLiteral("payee"), QStringLiteral("Transfer to Savings")},
            {QStringLiteral("category"), QStringLiteral("Transfer")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("toAccount"), QStringLiteral("Savings")},
            {QStringLiteral("amount"), -200.0},
            {QStringLiteral("type"), QStringLiteral("transfer")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        }));

        QCOMPARE(txs.totalOutflow(), 150.0); // Transfers excluded
        QCOMPARE(txs.totalInflow(), 0.0);
        QCOMPARE(accounts.totalNetWorth(), 1350.0); // 1000 - 150 + 500
    }

    void testBudgetsAndLoans()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        TransactionModel txs(&db, &accounts);

        const QDate today = QDate::currentDate();
        const QString thisMonthDate = QDate(today.year(), today.month(), 1).toString(Qt::ISODate);
        const QDate prevMonth = today.addMonths(-1);
        const QString prevMonthDate = QDate(prevMonth.year(), prevMonth.month(), 10).toString(Qt::ISODate);

        txs.addTransaction({
            {QStringLiteral("date"), thisMonthDate},
            {QStringLiteral("payee"), QStringLiteral("Cafe")},
            {QStringLiteral("category"), QStringLiteral("Dining Out")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -90.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });
        // Older month's expense should NOT count toward monthly budget
        txs.addTransaction({
            {QStringLiteral("date"), prevMonthDate},
            {QStringLiteral("payee"), QStringLiteral("Old Cafe")},
            {QStringLiteral("category"), QStringLiteral("Dining Out")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -50.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });

        BudgetModel budgets(&db, &txs);
        budgets.addBudget(QStringLiteral("Dining Out"), 100.0, QStringLiteral("#f59e0b"));
        QCOMPARE(budgets.totalSpent(), 90.0);
        QCOMPARE(budgets.warningCount(), 1); // 90% -> warning (not 140% over!)

        LoanModel loans(&db, &txs);
        loans.addLoan(QStringLiteral("Alex"), QStringLiteral("lent"), 100.0, QStringLiteral("Checking"),
                      QStringLiteral("2026-11-01"), QString(), QStringLiteral("Dinner split"));
        QCOMPARE(loans.totalLentOutstanding(), 100.0);
        QCOMPARE(loans.activeCount(), 1);

        const QString loanId = loans.index(0).data(LoanModel::IdRole).toString();
        loans.recordPayment(loanId, 100.0, QStringLiteral("Checking"), QStringLiteral("2026-11-10"), QStringLiteral("Settled"));
        QCOMPARE(loans.totalLentOutstanding(), 0.0);
        QCOMPARE(loans.settledCount(), 1);
    }

    void testCsvService()
    {
        CsvService csv;
        QCOMPARE(csv.normalizeDate(QStringLiteral("23/11/2026"), QStringLiteral("DD/MM/YYYY")), QStringLiteral("2026-11-23"));
        QCOMPARE(csv.normalizeDate(QStringLiteral("11/23/2026"), QStringLiteral("MM/DD/YYYY")), QStringLiteral("2026-11-23"));
        QCOMPARE(csv.normalizeDate(QStringLiteral("23 Nov 2026"), QStringLiteral("auto")), QStringLiteral("2026-11-23"));
        QCOMPARE(csv.normalizeDate(QStringLiteral("3 Nov 2026"), QStringLiteral("auto")), QStringLiteral("2026-11-03"));
        QCOMPARE(csv.normalizeDate(QStringLiteral("23-Nov-2026"), QStringLiteral("auto")), QStringLiteral("2026-11-23"));
        QCOMPARE(csv.normalizeDate(QStringLiteral("2026-11-23T14:30:00Z"), QStringLiteral("auto")), QStringLiteral("2026-11-23"));
        QCOMPARE(csv.guessCategory(QStringLiteral("Starbucks Coffee"), QString()), QStringLiteral("Dining Out"));
        QCOMPARE(csv.guessCategory(QStringLiteral("Monthly Salary"), QString()), QStringLiteral("Salary"));

        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const QString csvPath = dir.filePath(QStringLiteral("sbi.csv"));
        QFile f(csvPath);
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write("date,payee,category,amount,notes\r\n"
                "02/11/2026,SBI Card (Fuel Surcharge Waiver),Fuel,+8.62,Waiver\r\n"
                "02/11/2026,PVK Agency,Fuel,-872.93,Fuel purchase\r\n");
        f.close();

        const QVariantMap parsed = csv.parseCsvFile(csvPath);
        QVERIFY(parsed.value(QStringLiteral("ok")).toBool());
        QCOMPARE(parsed.value(QStringLiteral("rows")).toList().size(), 2);
    }

    void testMultipleCsvImportsDoNotCollideOnIds()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("SBI Card"), QStringLiteral("credit"), 0.0);
        TransactionModel txs(&db, &accounts);

        const QVariantList batch1 = {
            QVariantMap{
                {QStringLiteral("id"), QStringLiteral("imp-0")},
                {QStringLiteral("date"), QStringLiteral("2026-10-02")},
                {QStringLiteral("payee"), QStringLiteral("Amazon India")},
                {QStringLiteral("category"), QStringLiteral("Shopping")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), -500.0},
                {QStringLiteral("type"), QStringLiteral("expense")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
        };
        const QVariantList batch2 = {
            QVariantMap{
                {QStringLiteral("id"), QStringLiteral("imp-0")},
                {QStringLiteral("date"), QStringLiteral("2026-11-02")},
                {QStringLiteral("payee"), QStringLiteral("PVK Agency")},
                {QStringLiteral("category"), QStringLiteral("Fuel")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), -872.93},
                {QStringLiteral("type"), QStringLiteral("expense")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
            QVariantMap{
                {QStringLiteral("id"), QStringLiteral("imp-1")},
                {QStringLiteral("date"), QStringLiteral("2026-11-02")},
                {QStringLiteral("payee"), QStringLiteral("SBI Card (Fuel Surcharge Waiver)")},
                {QStringLiteral("category"), QStringLiteral("Fuel")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), 8.62},
                {QStringLiteral("type"), QStringLiteral("income")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
        };

        QCOMPARE(txs.importTransactions(batch1), 1);
        QCOMPARE(txs.importTransactions(batch2), 2);
        QCOMPARE(txs.rowCount(), 3);
    }

    void testCategoryAutoSyncFromImportedTransactions()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("SBI Card"), QStringLiteral("credit"), 0.0);
        TransactionModel txs(&db, &accounts);

        CategoryModel categories(&db, &txs);
        categories.load();
        const int initialCount = categories.rowCount();

        const QVariantList imported = {
            QVariantMap{
                {QStringLiteral("date"), QStringLiteral("2026-11-02")},
                {QStringLiteral("payee"), QStringLiteral("PVK Agency")},
                {QStringLiteral("category"), QStringLiteral("Fuel")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), -872.93},
                {QStringLiteral("type"), QStringLiteral("expense")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
            QVariantMap{
                {QStringLiteral("date"), QStringLiteral("2026-11-02")},
                {QStringLiteral("payee"), QStringLiteral("SBI Waiver")},
                {QStringLiteral("category"), QStringLiteral("Fuel")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), 8.62},
                {QStringLiteral("type"), QStringLiteral("income")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
            QVariantMap{
                {QStringLiteral("date"), QStringLiteral("2026-11-07")},
                {QStringLiteral("payee"), QStringLiteral("Airtel")},
                {QStringLiteral("category"), QStringLiteral("Mobile Recharge")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), -899.0},
                {QStringLiteral("type"), QStringLiteral("expense")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
            QVariantMap{
                {QStringLiteral("date"), QStringLiteral("2026-11-21")},
                {QStringLiteral("payee"), QStringLiteral("SBI Card Payment")},
                {QStringLiteral("category"), QStringLiteral("Credit Card Payment")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), 17112.07},
                {QStringLiteral("type"), QStringLiteral("income")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
            QVariantMap{
                {QStringLiteral("date"), QStringLiteral("2026-11-22")},
                {QStringLiteral("payee"), QStringLiteral("Internal Transfer")},
                {QStringLiteral("category"), QStringLiteral("Transfer")},
                {QStringLiteral("account"), QStringLiteral("SBI Card")},
                {QStringLiteral("amount"), -100.0},
                {QStringLiteral("type"), QStringLiteral("transfer")},
                {QStringLiteral("status"), QStringLiteral("cleared")},
            },
        };

        QCOMPARE(txs.importTransactions(imported), 5);
        QCOMPARE(categories.rowCount(), initialCount + 3);
        QVERIFY(categories.categoryNames().contains(QStringLiteral("Fuel")));
        QVERIFY(categories.categoryNames().contains(QStringLiteral("Mobile Recharge")));
        QVERIFY(categories.categoryNames().contains(QStringLiteral("Credit Card Payment")));
        QVERIFY(!categories.categoryNames().contains(QStringLiteral("Transfer")));

        // Verify inferred types
        for (int i = 0; i < categories.rowCount(); ++i) {
            const QString name = categories.index(i).data(CategoryModel::NameRole).toString();
            const QString type = categories.index(i).data(CategoryModel::TypeRole).toString();
            if (name == QStringLiteral("Fuel")) QCOMPARE(type, QStringLiteral("both"));
            if (name == QStringLiteral("Mobile Recharge")) QCOMPARE(type, QStringLiteral("expense"));
            if (name == QStringLiteral("Credit Card Payment")) QCOMPARE(type, QStringLiteral("income"));
        }

        // Verify reload from DB preserves synced categories
        CategoryModel reloaded(&db, &txs);
        reloaded.load();
        QCOMPARE(reloaded.rowCount(), initialCount + 3);
    }

    void testDashboardDateFilter()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 5000.0);
        TransactionModel txs(&db, &accounts);

        const QDate today = QDate::currentDate();
        const QDate lastMonth = today.addMonths(-1);
        const QString thisMonthDate = QDate(today.year(), today.month(), 1).toString(Qt::ISODate);
        const QString lastMonthDate = QDate(lastMonth.year(), lastMonth.month(), 10).toString(Qt::ISODate);

        txs.addTransaction({
            {QStringLiteral("date"), thisMonthDate},
            {QStringLiteral("payee"), QStringLiteral("Salary")},
            {QStringLiteral("category"), QStringLiteral("Salary")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), 2000.0},
            {QStringLiteral("type"), QStringLiteral("income")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });
        txs.addTransaction({
            {QStringLiteral("date"), thisMonthDate},
            {QStringLiteral("payee"), QStringLiteral("Grocery")},
            {QStringLiteral("category"), QStringLiteral("Groceries")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -400.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("pending")},
        });
        txs.addTransaction({
            {QStringLiteral("date"), lastMonthDate},
            {QStringLiteral("payee"), QStringLiteral("Fuel Station")},
            {QStringLiteral("category"), QStringLiteral("Fuel")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -150.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("flagged")},
        });

        // Default is current month ("this_month")
        QCOMPARE(txs.dashboardDatePreset(), QStringLiteral("this_month"));
        QCOMPARE(txs.dashboardFilteredCount(), 2);
        QCOMPARE(txs.dashboardInflow(), 2000.0);
        QCOMPARE(txs.dashboardOutflow(), 400.0);
        QCOMPARE(txs.dashboardPendingCount(), 1);
        QCOMPARE(txs.dashboardFlaggedCount(), 0);
        QCOMPARE(txs.dashboardCategoryBreakdown().size(), 1);
        QCOMPARE(txs.dashboardRecentTransactions().size(), 2);

        txs.setDashboardDatePreset(QStringLiteral("all"));
        QCOMPARE(txs.dashboardFilteredCount(), 3);
        QCOMPARE(txs.dashboardInflow(), 2000.0);
        QCOMPARE(txs.dashboardOutflow(), 550.0);

        txs.setDashboardDatePreset(QStringLiteral("last_month"));
        QCOMPARE(txs.dashboardFilteredCount(), 1);
        QCOMPARE(txs.dashboardInflow(), 0.0);
        QCOMPARE(txs.dashboardOutflow(), 150.0);
        QCOMPARE(txs.dashboardPendingCount(), 0);
        QCOMPARE(txs.dashboardFlaggedCount(), 1);

        txs.setDashboardDatePreset(QStringLiteral("custom"));
        txs.setDashboardStartDate(lastMonthDate);
        txs.setDashboardEndDate(lastMonthDate);
        QCOMPARE(txs.dashboardFilteredCount(), 1);
        QCOMPARE(txs.dashboardOutflow(), 150.0);

        txs.resetDashboardDateFilter();
        QCOMPARE(txs.dashboardDatePreset(), QStringLiteral("this_month"));
        QCOMPARE(txs.dashboardFilteredCount(), 2);

        // TransactionFilterProxyModel also defaults to current month
        TransactionFilterProxyModel proxy;
        proxy.setSourceModel(&txs);
        QCOMPARE(proxy.datePreset(), QStringLiteral("this_month"));
        QCOMPARE(proxy.activeFiltersCount(), 0);
        QCOMPARE(proxy.rowCount(), 2);

        proxy.setDatePreset(QStringLiteral("all"));
        QCOMPARE(proxy.activeFiltersCount(), 1);
        QCOMPARE(proxy.rowCount(), 3);

        proxy.clearAllFilters();
        QCOMPARE(proxy.datePreset(), QStringLiteral("this_month"));
        QCOMPARE(proxy.activeFiltersCount(), 0);
        QCOMPARE(proxy.rowCount(), 2);
    }

    void testCategoryRenameAndDeleteIntegrity()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 2000.0);
        TransactionModel txs(&db, &accounts);
        TransactionFilterProxyModel proxy;
        proxy.setSourceModel(&txs);
        proxy.setDatePreset(QStringLiteral("all"));

        BudgetModel budgets(&db, &txs);
        CategoryModel categories(&db, &txs);
        categories.load();

        QObject::connect(&categories, &CategoryModel::categoryRenamed,
                         &budgets, &BudgetModel::onCategoryRenamed);
        QObject::connect(&categories, &CategoryModel::categoryDeleted,
                         &budgets, &BudgetModel::onCategoryDeleted);
        QObject::connect(&categories, &CategoryModel::categoryRenamed,
                         &proxy, &TransactionFilterProxyModel::onCategoryRenamed);
        QObject::connect(&categories, &CategoryModel::categoryDeleted,
                         &proxy, &TransactionFilterProxyModel::onCategoryDeleted);

        // Duplicate name rejected (case-insensitive)
        QVERIFY(categories.addCategory(QStringLiteral("Coffee"), QStringLiteral("expense"), QStringLiteral("#f59e0b"), {}));
        QVERIFY(!categories.addCategory(QStringLiteral("coffee"), QStringLiteral("expense"), QStringLiteral("#f59e0b"), {}));

        QString coffeeId;
        for (int i = 0; i < categories.rowCount(); ++i) {
            if (categories.index(i).data(CategoryModel::NameRole).toString() == QStringLiteral("Coffee")) {
                coffeeId = categories.index(i).data(CategoryModel::IdRole).toString();
                break;
            }
        }
        QVERIFY(!coffeeId.isEmpty());

        const QString todayIso = QDate::currentDate().toString(Qt::ISODate);
        txs.addTransaction({
            {QStringLiteral("date"), todayIso},
            {QStringLiteral("payee"), QStringLiteral("Cafe")},
            {QStringLiteral("category"), QStringLiteral("Coffee")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -50.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });
        budgets.addBudget(QStringLiteral("Coffee"), 200.0, QStringLiteral("#f59e0b"));
        proxy.setFilterCategory(QStringLiteral("Coffee"));
        proxy.setActiveFilter(QStringLiteral("category:Coffee"));
        QCOMPARE(proxy.rowCount(), 1);

        // Renaming to existing category name rejected
        QVERIFY(!categories.updateCategory(coffeeId, QStringLiteral("Groceries"), QStringLiteral("expense"), QStringLiteral("#10b981"), {}));

        // Renaming to a new name updates transactions, budgets, and active proxy filters
        QVERIFY(categories.updateCategory(coffeeId, QStringLiteral("Cafes"), QStringLiteral("expense"), QStringLiteral("#ec4899"), {}));
        QCOMPARE(txs.index(0).data(TransactionModel::CategoryRole).toString(), QStringLiteral("Cafes"));
        QCOMPARE(txs.index(0).data(TransactionModel::CategoryColorRole).toString(), QStringLiteral("#ec4899"));
        QCOMPARE(budgets.index(0).data(BudgetModel::CategoryRole).toString(), QStringLiteral("Cafes"));
        QCOMPARE(budgets.index(0).data(BudgetModel::SpentRole).toDouble(), 50.0);
        QCOMPARE(proxy.filterCategory(), QStringLiteral("Cafes"));
        QCOMPARE(proxy.activeFilter(), QStringLiteral("category:Cafes"));
        QCOMPARE(proxy.rowCount(), 1);

        // Deleting a category with transactions without reassignment is rejected
        QVERIFY(!categories.deleteCategory(coffeeId, QString()));

        // Deleting with reassignment moves transactions, updates budget & filters
        QVERIFY(categories.deleteCategory(coffeeId, QStringLiteral("Dining Out")));
        QCOMPARE(txs.index(0).data(TransactionModel::CategoryRole).toString(), QStringLiteral("Dining Out"));
        QCOMPARE(budgets.rowCount(), 1);
        QCOMPARE(budgets.index(0).data(BudgetModel::CategoryRole).toString(), QStringLiteral("Dining Out"));
        QCOMPARE(budgets.index(0).data(BudgetModel::SpentRole).toDouble(), 50.0);
        QCOMPARE(proxy.filterCategory(), QStringLiteral("Dining Out"));
        QCOMPARE(proxy.activeFilter(), QStringLiteral("category:Dining Out"));
        QCOMPARE(proxy.rowCount(), 1);
    }

    void testDuplicateDetectionAndAccountDelete()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        accounts.addAccount(QStringLiteral("Savings"), QStringLiteral("savings"), 500.0);
        accounts.addAccount(QStringLiteral("TempCard"), QStringLiteral("credit"), 0.0);
        TransactionModel txs(&db, &accounts);

        txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-11-05")},
            {QStringLiteral("payee"), QStringLiteral("Amazon India")},
            {QStringLiteral("category"), QStringLiteral("Shopping")},
            {QStringLiteral("account"), QStringLiteral("TempCard")},
            {QStringLiteral("amount"), -250.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });
        txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-11-06")},
            {QStringLiteral("payee"), QStringLiteral("Transfer to Savings")},
            {QStringLiteral("category"), QStringLiteral("Transfer")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("toAccount"), QStringLiteral("Savings")},
            {QStringLiteral("amount"), -200.0},
            {QStringLiteral("type"), QStringLiteral("transfer")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        });

        // Duplicate detection
        QVERIFY(txs.isDuplicateTransaction(QStringLiteral("2026-11-05"), -250.0, QStringLiteral("amazon india"), QStringLiteral("tempcard")));
        QVERIFY(!txs.isDuplicateTransaction(QStringLiteral("2026-11-05"), -251.0, QStringLiteral("Amazon India"), QStringLiteral("TempCard")));
        QVERIFY(!txs.isDuplicateTransaction(QStringLiteral("2026-11-06"), -250.0, QStringLiteral("Amazon India"), QStringLiteral("TempCard")));

        // Account transaction count
        QCOMPARE(accounts.transactionCountForAccount(QStringLiteral("TempCard")), 1);
        QCOMPARE(accounts.transactionCountForAccount(QStringLiteral("Savings")), 1);

        // Delete TempCard and reassign its transaction & -250 balance to Checking
        QVERIFY(accounts.deleteAccount(QStringLiteral("TempCard"), QStringLiteral("Checking"), false));
        txs.refresh();
        QCOMPARE(accounts.rowCount(), 2);
        // Checking had 1000 - 200 = 800, plus TempCard (-250) = 550; Savings = 700
        QCOMPARE(accounts.totalNetWorth(), 1250.0);
        QCOMPARE(accounts.transactionCountForAccount(QStringLiteral("Checking")), 2);

        // Delete Savings along with its transfer transaction -> reverts +200 back to Checking (550 + 200 = 750)
        QVERIFY(accounts.deleteAccount(QStringLiteral("Savings"), QString(), true));
        txs.refresh();
        QCOMPARE(accounts.rowCount(), 1);
        QCOMPARE(txs.rowCount(), 1);
        QCOMPARE(accounts.totalNetWorth(), 750.0);
    }

    void testUpdateMissingTxAndLoanPaymentCleanup()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("test.db"))));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        TransactionModel txs(&db, &accounts);

        // Updating a non-existent transaction must fail and leave account balance untouched
        QVERIFY(!txs.updateTransaction({
            {QStringLiteral("id"), QStringLiteral("does-not-exist")},
            {QStringLiteral("date"), QStringLiteral("2026-12-01")},
            {QStringLiteral("payee"), QStringLiteral("Ghost")},
            {QStringLiteral("category"), QStringLiteral("Other")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -500.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        }));
        QCOMPARE(accounts.totalNetWorth(), 1000.0);

        // Deleting a loan cleans up its orphaned payments both in memory and in DB
        LoanModel loans(&db, &txs);
        loans.addLoan(QStringLiteral("Sam"), QStringLiteral("lent"), 300.0, QStringLiteral("Checking"),
                      QStringLiteral("2026-12-01"), QString(), QString());
        const QString loanId = loans.index(0).data(LoanModel::IdRole).toString();
        loans.recordPayment(loanId, 100.0, QStringLiteral("Checking"), QStringLiteral("2026-12-05"), QStringLiteral("Part 1"));
        QCOMPARE(loans.paymentsForLoan(loanId).size(), 1);

        loans.deleteLoan(loanId);
        QCOMPARE(loans.rowCount(), 0);
        QCOMPARE(loans.paymentsForLoan(loanId).size(), 0);

        LoanModel reloaded(&db, &txs);
        reloaded.load();
        QCOMPARE(reloaded.paymentsForLoan(loanId).size(), 0);
    }

    void testSecureKeyringAndDbPermissions()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const QString dbPath = dir.filePath(QStringLiteral("secure.db"));

        DatabaseManager db;
        QVERIFY(db.initialize(dbPath));

        // Verify DB file permissions are restricted to owner (no group/other access)
        const QFileDevice::Permissions perms = QFile::permissions(dbPath);
        QVERIFY(perms.testFlag(QFileDevice::ReadOwner));
        QVERIFY(perms.testFlag(QFileDevice::WriteOwner));
        QVERIFY(!perms.testFlag(QFileDevice::ReadGroup));
        QVERIFY(!perms.testFlag(QFileDevice::ReadOther));

        // 1. Test saving keys via keyring strips them from SQLite
        SecretStore::setInMemoryBackendForTesting(true);
        SecretStore::clearInMemoryBackendForTesting();

        SettingsManager mgr(&db);
        mgr.saveAIConfig({
            {QStringLiteral("enabled"), true},
            {QStringLiteral("provider"), QStringLiteral("gemini")},
            {QStringLiteral("geminiApiKey"), QStringLiteral("secret-gem-key")},
            {QStringLiteral("openaiApiKey"), QStringLiteral("secret-oai-key")},
        });
        QVERIFY(mgr.usingSecureKeyring());

        const auto rawJson = db.getSetting(QStringLiteral("ai_config"));
        QVERIFY(rawJson.has_value());
        QVERIFY(!rawJson->contains(QStringLiteral("secret-gem-key")));
        QVERIFY(!rawJson->contains(QStringLiteral("secret-oai-key")));

        // Reload picks keys back up from SecretStore
        SettingsManager reloaded(&db);
        reloaded.load();
        QCOMPARE(reloaded.aiConfig().geminiApiKey, QStringLiteral("secret-gem-key"));
        QCOMPARE(reloaded.aiConfig().openaiApiKey, QStringLiteral("secret-oai-key"));

        // 2. Test automatic migration of legacy plaintext keys from SQLite into SecretStore
        SecretStore::clearInMemoryBackendForTesting();
        db.setSetting(QStringLiteral("ai_config"), QStringLiteral(
            R"({"enabled":true,"provider":"anthropic","anthropicApiKey":"legacy-plain-key"})"));

        SettingsManager migrated(&db);
        migrated.load();
        QCOMPARE(migrated.aiConfig().anthropicApiKey, QStringLiteral("legacy-plain-key"));
        const auto afterMigrate = db.getSetting(QStringLiteral("ai_config"));
        QVERIFY(afterMigrate.has_value());
        QVERIFY(!afterMigrate->contains(QStringLiteral("legacy-plain-key")));
        QCOMPARE(SecretStore::lookupSecret(QStringLiteral("anthropicApiKey")).value_or(QString()), QStringLiteral("legacy-plain-key"));

        // 3. Test graceful fallback when keyring is unavailable
        SecretStore::setInMemoryBackendForTesting(false);
        SecretStore::setDisabledForTesting(true);
        SettingsManager fallbackMgr(&db);
        fallbackMgr.saveAIConfig({
            {QStringLiteral("enabled"), true},
            {QStringLiteral("provider"), QStringLiteral("openai")},
            {QStringLiteral("openaiApiKey"), QStringLiteral("fallback-key")},
        });
        QVERIFY(!fallbackMgr.usingSecureKeyring());
        SettingsManager fallbackReload(&db);
        fallbackReload.load();
        QCOMPARE(fallbackReload.aiConfig().openaiApiKey, QStringLiteral("fallback-key"));

        SecretStore::setDisabledForTesting(false);
    }

    void testReminderScheduleMatching()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("rem.db"))));
        NotificationService notify;
        ReminderService rem(&db, &notify);

        // Daily every 2 days starting 2026-12-01, ends on 2026-12-05
        rem.saveConfig({
            {QStringLiteral("enabled"), true},
            {QStringLiteral("frequency"), QStringLiteral("day")},
            {QStringLiteral("interval"), 2},
            {QStringLiteral("starts"), QStringLiteral("2026-12-01")},
            {QStringLiteral("endsMode"), QStringLiteral("on")},
            {QStringLiteral("endsDate"), QStringLiteral("2026-12-05")},
        });
        QVERIFY(!rem.matchesSchedule(QDate(2026, 11, 30)));
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 1)));
        QVERIFY(!rem.matchesSchedule(QDate(2026, 12, 2)));
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 3)));
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 5)));
        QVERIFY(!rem.matchesSchedule(QDate(2026, 12, 7)));

        // Weekly on Mon (1) and Fri (5) every 2 weeks starting 2026-12-01 (Tue)
        rem.saveConfig({
            {QStringLiteral("frequency"), QStringLiteral("week")},
            {QStringLiteral("interval"), 2},
            {QStringLiteral("weekDays"), QVariantList{1, 5}},
            {QStringLiteral("starts"), QStringLiteral("2026-12-01")},
            {QStringLiteral("endsMode"), QStringLiteral("never")},
        });
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 4)));  // Fri of week 0
        QVERIFY(!rem.matchesSchedule(QDate(2026, 12, 11))); // Fri of week 1 (skipped)
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 14))); // Mon of week 2
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 18))); // Fri of week 2

        // Monthly on last Friday
        rem.saveConfig({
            {QStringLiteral("frequency"), QStringLiteral("month")},
            {QStringLiteral("interval"), 1},
            {QStringLiteral("monthMode"), QStringLiteral("weekday")},
            {QStringLiteral("monthWeekOrdinal"), QStringLiteral("last")},
            {QStringLiteral("monthWeekDay"), 5}, // Friday
            {QStringLiteral("starts"), QStringLiteral("2026-12-01")},
        });
        QVERIFY(!rem.matchesSchedule(QDate(2026, 12, 18)));
        QVERIFY(rem.matchesSchedule(QDate(2026, 12, 25))); // Last Friday of Dec 2026

        // Yearly
        rem.saveConfig({
            {QStringLiteral("frequency"), QStringLiteral("year")},
            {QStringLiteral("interval"), 1},
            {QStringLiteral("starts"), QStringLiteral("2026-03-15")},
        });
        QVERIFY(rem.matchesSchedule(QDate(2026, 3, 15)));
        QVERIFY(rem.matchesSchedule(QDate(2027, 3, 15)));
        QVERIFY(!rem.matchesSchedule(QDate(2027, 3, 16)));
    }

    void testDatabaseBackupRestoreAndBalanceRollbacks()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());
        const QString dbPath = dir.filePath(QStringLiteral("live.db"));
        const QString backupPath = dir.filePath(QStringLiteral("backup.db"));

        DatabaseManager db;
        QVERIFY(db.initialize(dbPath));

        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        accounts.addAccount(QStringLiteral("Savings"), QStringLiteral("savings"), 500.0);
        TransactionModel txs(&db, &accounts);

        // Add expense, edit amount & account, then delete -> verify exact balance rollback
        QVERIFY(txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-12-05")},
            {QStringLiteral("payee"), QStringLiteral("Shop")},
            {QStringLiteral("category"), QStringLiteral("Shopping")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -100.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        }));
        QCOMPARE(accounts.totalNetWorth(), 1400.0);

        const QString txId = txs.index(0).data(TransactionModel::IdRole).toString();
        QVERIFY(txs.updateTransaction({
            {QStringLiteral("id"), txId},
            {QStringLiteral("date"), QStringLiteral("2026-12-05")},
            {QStringLiteral("payee"), QStringLiteral("Shop Updated")},
            {QStringLiteral("category"), QStringLiteral("Shopping")},
            {QStringLiteral("account"), QStringLiteral("Savings")},
            {QStringLiteral("amount"), -250.0},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
        }));
        QCOMPARE(accounts.totalNetWorth(), 1250.0); // Checking back to 1000, Savings 500 - 250 = 250

        // Take backup at known state (net worth 1250, 1 tx)
        QVERIFY(db.backupDatabase(backupPath));
        QVERIFY(QFile::exists(backupPath));

        // Mutate live DB (delete transaction -> net worth 1500, 0 txs)
        QVERIFY(txs.deleteTransaction(txId));
        QCOMPARE(accounts.totalNetWorth(), 1500.0);
        QCOMPARE(txs.rowCount(), 0);

        // Reject invalid non-SQLite file without corrupting live DB
        const QString badFile = dir.filePath(QStringLiteral("bad.db"));
        {
            QFile f(badFile);
            QVERIFY(f.open(QIODevice::WriteOnly));
            f.write("not a sqlite file");
        }
        QVERIFY(!db.restoreDatabase(badFile));
        accounts.refresh();
        QCOMPARE(accounts.totalNetWorth(), 1500.0);

        // Restore real backup -> back to 1250 and 1 tx
        QVERIFY(db.restoreDatabase(backupPath));
        accounts.refresh();
        txs.refresh();
        QCOMPARE(accounts.totalNetWorth(), 1250.0);
        QCOMPARE(txs.rowCount(), 1);
        QCOMPARE(txs.index(0).data(TransactionModel::PayeeRole).toString(), QStringLiteral("Shop Updated"));
    }

    void testCsvRfc4180EdgeCasesAndRoundTrip()
    {
        QTemporaryDir dir;
        QVERIFY(dir.isValid());

        DatabaseManager db;
        QVERIFY(db.initialize(dir.filePath(QStringLiteral("csv.db"))));
        AccountModel accounts(&db);
        accounts.addAccount(QStringLiteral("Checking"), QStringLiteral("checking"), 1000.0);
        TransactionModel txs(&db, &accounts);

        // Payee with comma & quotes, notes with newline
        QVERIFY(txs.addTransaction({
            {QStringLiteral("date"), QStringLiteral("2026-12-10")},
            {QStringLiteral("payee"), QStringLiteral("Acme, \"Best\" Corp")},
            {QStringLiteral("category"), QStringLiteral("Shopping")},
            {QStringLiteral("account"), QStringLiteral("Checking")},
            {QStringLiteral("amount"), -42.50},
            {QStringLiteral("type"), QStringLiteral("expense")},
            {QStringLiteral("status"), QStringLiteral("cleared")},
            {QStringLiteral("notes"), QStringLiteral("Line 1\nLine 2, detail")},
        }));

        CsvService csv;
        const QString exported = dir.filePath(QStringLiteral("export.csv"));
        QCOMPARE(csv.exportTransactionsToCsv(&txs, exported), exported);

        const QVariantMap parsed = csv.parseCsvFile(exported);
        QVERIFY(parsed.value(QStringLiteral("ok")).toBool());
        const QVariantList rows = parsed.value(QStringLiteral("rows")).toList();
        QCOMPARE(rows.size(), 1);
        const QVariantMap row = rows.first().toMap();
        QCOMPARE(row.value(QStringLiteral("Payee")).toString(), QStringLiteral("Acme, \"Best\" Corp"));
        QCOMPARE(row.value(QStringLiteral("Notes")).toString(), QStringLiteral("Line 1\nLine 2, detail"));
        QCOMPARE(row.value(QStringLiteral("Amount")).toString(), QStringLiteral("-42.50"));
    }
};

QTEST_MAIN(FinlyTests)
#include "test_finly.moc"
