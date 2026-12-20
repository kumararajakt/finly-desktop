#pragma once

#include "../core/DatabaseManager.h"
#include "../core/Types.h"
#include "AccountModel.h"

#include <QAbstractListModel>
#include <QSortFilterProxyModel>
#include <QVariantList>
#include <QVariantMap>

namespace Finly {

class TransactionModel : public QAbstractListModel
{
    Q_OBJECT

    Q_PROPERTY(int count READ rowCount NOTIFY transactionsChanged)
    Q_PROPERTY(double totalInflow READ totalInflow NOTIFY transactionsChanged)
    Q_PROPERTY(double totalOutflow READ totalOutflow NOTIFY transactionsChanged)
    Q_PROPERTY(double netCashFlow READ netCashFlow NOTIFY transactionsChanged)
    Q_PROPERTY(double savingsRate READ savingsRate NOTIFY transactionsChanged)
    Q_PROPERTY(int pendingCount READ pendingCount NOTIFY transactionsChanged)
    Q_PROPERTY(int flaggedCount READ flaggedCount NOTIFY transactionsChanged)

    // Dashboard date filter & reactive metrics
    Q_PROPERTY(QString dashboardDatePreset READ dashboardDatePreset WRITE setDashboardDatePreset NOTIFY dashboardFilterChanged)
    Q_PROPERTY(QString dashboardStartDate READ dashboardStartDate WRITE setDashboardStartDate NOTIFY dashboardFilterChanged)
    Q_PROPERTY(QString dashboardEndDate READ dashboardEndDate WRITE setDashboardEndDate NOTIFY dashboardFilterChanged)
    Q_PROPERTY(double dashboardInflow READ dashboardInflow NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(double dashboardOutflow READ dashboardOutflow NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(double dashboardNetCashFlow READ dashboardNetCashFlow NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(double dashboardSavingsRate READ dashboardSavingsRate NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(int dashboardPendingCount READ dashboardPendingCount NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(int dashboardFlaggedCount READ dashboardFlaggedCount NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(int dashboardFilteredCount READ dashboardFilteredCount NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(QVariantList dashboardCategoryBreakdown READ dashboardCategoryBreakdown NOTIFY dashboardMetricsChanged)
    Q_PROPERTY(QVariantList dashboardRecentTransactions READ dashboardRecentTransactions NOTIFY dashboardMetricsChanged)

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        DateRole,
        PayeeRole,
        CategoryRole,
        CategoryColorRole,
        AccountRole,
        ToAccountRole,
        AmountRole,
        TypeRole,
        StatusRole,
        NotesRole
    };

    explicit TransactionModel(DatabaseManager *db, AccountModel *accountModel, QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    const QVector<Transaction> &items() const;

    double totalInflow() const;
    double totalOutflow() const;
    double netCashFlow() const;
    double savingsRate() const;
    int pendingCount() const;
    int flaggedCount() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE bool addTransaction(const QVariantMap &txMap);
    Q_INVOKABLE bool updateTransaction(const QVariantMap &txMap);
    Q_INVOKABLE bool deleteTransaction(const QString &id);
    Q_INVOKABLE QString toggleFlagTransaction(const QString &id);
    Q_INVOKABLE int importTransactions(const QVariantList &txList);
    Q_INVOKABLE QVariantList categoryBreakdown() const;
    Q_INVOKABLE double spentForCategory(const QString &category, const QString &period = QStringLiteral("monthly")) const;
    Q_INVOKABLE bool isDuplicateTransaction(const QString &date, double amount, const QString &payee, const QString &account) const;

    QString dashboardDatePreset() const;
    void setDashboardDatePreset(const QString &preset);
    QString dashboardStartDate() const;
    void setDashboardStartDate(const QString &date);
    QString dashboardEndDate() const;
    void setDashboardEndDate(const QString &date);
    Q_INVOKABLE void resetDashboardDateFilter();

    double dashboardInflow() const;
    double dashboardOutflow() const;
    double dashboardNetCashFlow() const;
    double dashboardSavingsRate() const;
    int dashboardPendingCount() const;
    int dashboardFlaggedCount() const;
    int dashboardFilteredCount() const;
    QVariantList dashboardCategoryBreakdown() const;
    QVariantList dashboardRecentTransactions() const;

    static bool matchesDateFilter(const QString &dateStr, const QString &preset,
                                  const QString &customStart, const QString &customEnd);

Q_SIGNALS:
    void transactionsChanged();
    void dashboardFilterChanged();
    void dashboardMetricsChanged();

private:
    static Transaction mapToTransaction(const QVariantMap &m);
    bool matchesDashboardDate(const QString &dateStr) const;

    DatabaseManager *m_db = nullptr;
    AccountModel *m_accountModel = nullptr;
    QVector<Transaction> m_transactions;
    QString m_dashboardDatePreset = QStringLiteral("this_month");
    QString m_dashboardStartDate;
    QString m_dashboardEndDate;
};

class TransactionFilterProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT

    Q_PROPERTY(QString searchQuery READ searchQuery WRITE setSearchQuery NOTIFY filterChanged)
    Q_PROPERTY(QString activeFilter READ activeFilter WRITE setActiveFilter NOTIFY filterChanged)
    Q_PROPERTY(QString filterAccount READ filterAccount WRITE setFilterAccount NOTIFY filterChanged)
    Q_PROPERTY(QString filterCategory READ filterCategory WRITE setFilterCategory NOTIFY filterChanged)
    Q_PROPERTY(QString datePreset READ datePreset WRITE setDatePreset NOTIFY filterChanged)
    Q_PROPERTY(QString customStartDate READ customStartDate WRITE setCustomStartDate NOTIFY filterChanged)
    Q_PROPERTY(QString customEndDate READ customEndDate WRITE setCustomEndDate NOTIFY filterChanged)
    Q_PROPERTY(QString minAmount READ minAmount WRITE setMinAmount NOTIFY filterChanged)
    Q_PROPERTY(QString maxAmount READ maxAmount WRITE setMaxAmount NOTIFY filterChanged)
    Q_PROPERTY(int activeFiltersCount READ activeFiltersCount NOTIFY filterChanged)
    Q_PROPERTY(int filteredCount READ rowCount NOTIFY filterChanged)

public:
    explicit TransactionFilterProxyModel(QObject *parent = nullptr);

    QString searchQuery() const;
    void setSearchQuery(const QString &q);

    QString activeFilter() const;
    void setActiveFilter(const QString &f);

    QString filterAccount() const;
    void setFilterAccount(const QString &acc);

    QString filterCategory() const;
    void setFilterCategory(const QString &cat);

    QString datePreset() const;
    void setDatePreset(const QString &preset);

    QString customStartDate() const;
    void setCustomStartDate(const QString &d);

    QString customEndDate() const;
    void setCustomEndDate(const QString &d);

    QString minAmount() const;
    void setMinAmount(const QString &v);

    QString maxAmount() const;
    void setMaxAmount(const QString &v);

    int activeFiltersCount() const;

    Q_INVOKABLE void clearAllFilters();
    Q_INVOKABLE void sortByField(const QString &field, bool ascending);

    void setSourceModel(QAbstractItemModel *sourceModel) override;

public Q_SLOTS:
    void onCategoryRenamed(const QString &oldName, const QString &newName, const QString &newColor);
    void onCategoryDeleted(const QString &oldName, const QString &reassignedTo);

Q_SIGNALS:
    void filterChanged();

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;
    bool lessThan(const QModelIndex &left, const QModelIndex &right) const override;

private:
    template<typename Fn>
    void applyFilterChange(Fn &&fn)
    {
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
        beginFilterChange();
        fn();
        endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
        fn();
        invalidateFilter();
#endif
    }

    QString m_searchQuery;
    QString m_activeFilter = QStringLiteral("all");
    QString m_filterAccount;
    QString m_filterCategory;
    QString m_datePreset = QStringLiteral("this_month");
    QString m_customStartDate;
    QString m_customEndDate;
    QString m_minAmount;
    QString m_maxAmount;
    QString m_sortField = QStringLiteral("date");
};

} // namespace Finly
