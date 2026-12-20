#include "TransactionModel.h"

#include <QDate>
#include <QMap>
#include <algorithm>
#include <cmath>

namespace Finly {

TransactionModel::TransactionModel(DatabaseManager *db, AccountModel *accountModel, QObject *parent)
    : QAbstractListModel(parent)
    , m_db(db)
    , m_accountModel(accountModel)
{
}

int TransactionModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_transactions.size();
}

QVariant TransactionModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_transactions.size()) {
        return {};
    }
    const Transaction &t = m_transactions.at(index.row());
    switch (role) {
    case IdRole:
        return t.id;
    case DateRole:
        return t.date;
    case PayeeRole:
        return t.payee;
    case CategoryRole:
        return t.category;
    case CategoryColorRole:
        return t.categoryColor;
    case AccountRole:
        return t.account;
    case ToAccountRole:
        return t.toAccount;
    case AmountRole:
        return t.amount;
    case TypeRole:
        return t.type;
    case StatusRole:
        return t.status;
    case NotesRole:
        return t.notes;
    default:
        return {};
    }
}

QHash<int, QByteArray> TransactionModel::roleNames() const
{
    return {
        {IdRole, "txId"},
        {DateRole, "date"},
        {PayeeRole, "payee"},
        {CategoryRole, "category"},
        {CategoryColorRole, "categoryColor"},
        {AccountRole, "account"},
        {ToAccountRole, "toAccount"},
        {AmountRole, "amount"},
        {TypeRole, "txType"},
        {StatusRole, "status"},
        {NotesRole, "notes"},
    };
}

const QVector<Transaction> &TransactionModel::items() const
{
    return m_transactions;
}

double TransactionModel::totalInflow() const
{
    double sum = 0.0;
    for (const auto &t : m_transactions) {
        if (t.amount > 0.0 && t.type != QStringLiteral("transfer")) {
            sum += t.amount;
        }
    }
    return sum;
}

double TransactionModel::totalOutflow() const
{
    double sum = 0.0;
    for (const auto &t : m_transactions) {
        if (t.amount < 0.0 && t.type != QStringLiteral("transfer")) {
            sum += std::abs(t.amount);
        }
    }
    return sum;
}

double TransactionModel::netCashFlow() const
{
    return totalInflow() - totalOutflow();
}

double TransactionModel::savingsRate() const
{
    const double inflow = totalInflow();
    if (inflow <= 0.0) {
        return 0.0;
    }
    return std::max(0.0, (netCashFlow() / inflow) * 100.0);
}

int TransactionModel::pendingCount() const
{
    int count = 0;
    for (const auto &t : m_transactions) {
        if (t.status == QStringLiteral("pending")) {
            ++count;
        }
    }
    return count;
}

int TransactionModel::flaggedCount() const
{
    int count = 0;
    for (const auto &t : m_transactions) {
        if (t.status == QStringLiteral("flagged")) {
            ++count;
        }
    }
    return count;
}

void TransactionModel::refresh()
{
    if (!m_db) {
        return;
    }
    beginResetModel();
    m_transactions = m_db->getTransactions();
    endResetModel();
    Q_EMIT transactionsChanged();
    Q_EMIT dashboardMetricsChanged();
}

Transaction TransactionModel::mapToTransaction(const QVariantMap &m)
{
    Transaction t;
    t.id = m.value(QStringLiteral("id")).toString();
    t.date = m.value(QStringLiteral("date")).toString();
    t.payee = m.value(QStringLiteral("payee")).toString();
    t.category = m.value(QStringLiteral("category")).toString();
    t.categoryColor = m.value(QStringLiteral("categoryColor")).toString();
    t.account = m.value(QStringLiteral("account")).toString();
    t.toAccount = m.value(QStringLiteral("toAccount")).toString();
    t.amount = m.value(QStringLiteral("amount")).toDouble();
    t.type = m.value(QStringLiteral("type")).toString();
    t.status = m.value(QStringLiteral("status"), QStringLiteral("cleared")).toString();
    t.notes = m.value(QStringLiteral("notes")).toString();
    return t;
}

bool TransactionModel::addTransaction(const QVariantMap &txMap)
{
    if (!m_db) {
        return false;
    }
    if (m_db->addTransaction(mapToTransaction(txMap))) {
        refresh();
        if (m_accountModel) {
            m_accountModel->refresh();
        }
        return true;
    }
    return false;
}

bool TransactionModel::updateTransaction(const QVariantMap &txMap)
{
    if (!m_db) {
        return false;
    }
    if (m_db->updateTransaction(mapToTransaction(txMap))) {
        refresh();
        if (m_accountModel) {
            m_accountModel->refresh();
        }
        return true;
    }
    return false;
}

bool TransactionModel::deleteTransaction(const QString &id)
{
    if (!m_db) {
        return false;
    }
    if (m_db->deleteTransaction(id)) {
        refresh();
        if (m_accountModel) {
            m_accountModel->refresh();
        }
        return true;
    }
    return false;
}

QString TransactionModel::toggleFlagTransaction(const QString &id)
{
    if (!m_db) {
        return {};
    }
    const QString next = m_db->toggleFlagTransaction(id);
    if (!next.isEmpty()) {
        refresh();
    }
    return next;
}

int TransactionModel::importTransactions(const QVariantList &txList)
{
    if (!m_db) {
        return 0;
    }
    QVector<Transaction> items;
    items.reserve(txList.size());
    for (const QVariant &v : txList) {
        items.append(mapToTransaction(v.toMap()));
    }
    const int imported = m_db->importTransactions(items);
    if (imported > 0) {
        refresh();
        if (m_accountModel) {
            m_accountModel->refresh();
        }
    }
    return imported;
}

QVariantList TransactionModel::categoryBreakdown() const
{
    const double totalExp = totalOutflow();
    if (totalExp <= 0.0) {
        return {};
    }

    struct CatAgg {
        double total = 0.0;
        QString color = QStringLiteral("#64748b");
    };
    QMap<QString, CatAgg> map;

    for (const auto &t : m_transactions) {
        if (t.amount < 0.0 && t.type != QStringLiteral("transfer")) {
            auto &entry = map[t.category];
            entry.total += std::abs(t.amount);
            if (!t.categoryColor.isEmpty()) {
                entry.color = t.categoryColor;
            }
        }
    }

    QVector<QPair<QString, CatAgg>> sorted;
    for (auto it = map.cbegin(); it != map.cend(); ++it) {
        sorted.append({it.key(), it.value()});
    }
    std::sort(sorted.begin(), sorted.end(), [](const auto &a, const auto &b) {
        return a.second.total > b.second.total;
    });

    QVariantList result;
    for (const auto &pair : sorted) {
        result.append(QVariantMap{
            {QStringLiteral("name"), pair.first},
            {QStringLiteral("amount"), pair.second.total},
            {QStringLiteral("percentage"), qRound((pair.second.total / totalExp) * 100.0)},
            {QStringLiteral("color"), pair.second.color},
        });
    }
    return result;
}

double TransactionModel::spentForCategory(const QString &category, const QString &period) const
{
    double sum = 0.0;
    const QString norm = category.trimmed().toLower();
    const QString preset = (period == QStringLiteral("yearly"))
        ? QStringLiteral("this_year")
        : ((period == QStringLiteral("all")) ? QStringLiteral("all") : QStringLiteral("this_month"));

    for (const auto &t : m_transactions) {
        if (t.category.trimmed().toLower() == norm
            && t.amount < 0.0
            && t.type != QStringLiteral("transfer")
            && matchesDateFilter(t.date, preset, QString(), QString())) {
            sum += std::abs(t.amount);
        }
    }
    return sum;
}

bool TransactionModel::isDuplicateTransaction(const QString &date, double amount, const QString &payee, const QString &account) const
{
    const QString normDate = date.trimmed();
    const QString normPayee = payee.trimmed().toLower();
    const QString normAcc = account.trimmed().toLower();
    for (const auto &t : m_transactions) {
        if (t.date == normDate
            && std::abs(t.amount - amount) < 0.005
            && t.payee.trimmed().toLower() == normPayee
            && t.account.trimmed().toLower() == normAcc) {
            return true;
        }
    }
    return false;
}

bool TransactionModel::matchesDateFilter(const QString &dateStr, const QString &preset,
                                         const QString &customStart, const QString &customEnd)
{
    if (preset.isEmpty() || preset == QStringLiteral("all")) {
        return true;
    }
    if (preset == QStringLiteral("custom")) {
        const QString s = customStart.trimmed();
        const QString e = customEnd.trimmed();
        if (!s.isEmpty() && dateStr < s) {
            return false;
        }
        if (!e.isEmpty() && dateStr > e) {
            return false;
        }
        return true;
    }

    const QDate txDate = QDate::fromString(dateStr, Qt::ISODate);
    if (!txDate.isValid()) {
        return false;
    }
    const QDate today = QDate::currentDate();
    if (preset == QStringLiteral("this_month")) {
        return txDate.year() == today.year() && txDate.month() == today.month();
    }
    if (preset == QStringLiteral("last_month")) {
        const QDate lastMonth = today.addMonths(-1);
        return txDate.year() == lastMonth.year() && txDate.month() == lastMonth.month();
    }
    if (preset == QStringLiteral("last_30_days")) {
        return txDate >= today.addDays(-30) && txDate <= today;
    }
    if (preset == QStringLiteral("this_year")) {
        return txDate.year() == today.year();
    }
    return true;
}

bool TransactionModel::matchesDashboardDate(const QString &dateStr) const
{
    return matchesDateFilter(dateStr, m_dashboardDatePreset, m_dashboardStartDate, m_dashboardEndDate);
}

QString TransactionModel::dashboardDatePreset() const { return m_dashboardDatePreset; }

void TransactionModel::setDashboardDatePreset(const QString &preset)
{
    const QString norm = preset.isEmpty() ? QStringLiteral("all") : preset;
    if (m_dashboardDatePreset == norm) {
        return;
    }
    m_dashboardDatePreset = norm;
    Q_EMIT dashboardFilterChanged();
    Q_EMIT dashboardMetricsChanged();
}

QString TransactionModel::dashboardStartDate() const { return m_dashboardStartDate; }

void TransactionModel::setDashboardStartDate(const QString &date)
{
    if (m_dashboardStartDate == date) {
        return;
    }
    m_dashboardStartDate = date;
    Q_EMIT dashboardFilterChanged();
    Q_EMIT dashboardMetricsChanged();
}

QString TransactionModel::dashboardEndDate() const { return m_dashboardEndDate; }

void TransactionModel::setDashboardEndDate(const QString &date)
{
    if (m_dashboardEndDate == date) {
        return;
    }
    m_dashboardEndDate = date;
    Q_EMIT dashboardFilterChanged();
    Q_EMIT dashboardMetricsChanged();
}

void TransactionModel::resetDashboardDateFilter()
{
    if (m_dashboardDatePreset == QStringLiteral("this_month") && m_dashboardStartDate.isEmpty() && m_dashboardEndDate.isEmpty()) {
        return;
    }
    m_dashboardDatePreset = QStringLiteral("this_month");
    m_dashboardStartDate.clear();
    m_dashboardEndDate.clear();
    Q_EMIT dashboardFilterChanged();
    Q_EMIT dashboardMetricsChanged();
}

double TransactionModel::dashboardInflow() const
{
    double sum = 0.0;
    for (const auto &t : m_transactions) {
        if (t.amount > 0.0 && t.type != QStringLiteral("transfer") && matchesDashboardDate(t.date)) {
            sum += t.amount;
        }
    }
    return sum;
}

double TransactionModel::dashboardOutflow() const
{
    double sum = 0.0;
    for (const auto &t : m_transactions) {
        if (t.amount < 0.0 && t.type != QStringLiteral("transfer") && matchesDashboardDate(t.date)) {
            sum += std::abs(t.amount);
        }
    }
    return sum;
}

double TransactionModel::dashboardNetCashFlow() const
{
    return dashboardInflow() - dashboardOutflow();
}

double TransactionModel::dashboardSavingsRate() const
{
    const double inflow = dashboardInflow();
    if (inflow <= 0.0) {
        return 0.0;
    }
    return std::max(0.0, (dashboardNetCashFlow() / inflow) * 100.0);
}

int TransactionModel::dashboardPendingCount() const
{
    int count = 0;
    for (const auto &t : m_transactions) {
        if (t.status == QStringLiteral("pending") && matchesDashboardDate(t.date)) {
            ++count;
        }
    }
    return count;
}

int TransactionModel::dashboardFlaggedCount() const
{
    int count = 0;
    for (const auto &t : m_transactions) {
        if (t.status == QStringLiteral("flagged") && matchesDashboardDate(t.date)) {
            ++count;
        }
    }
    return count;
}

int TransactionModel::dashboardFilteredCount() const
{
    int count = 0;
    for (const auto &t : m_transactions) {
        if (matchesDashboardDate(t.date)) {
            ++count;
        }
    }
    return count;
}

QVariantList TransactionModel::dashboardCategoryBreakdown() const
{
    const double totalExp = dashboardOutflow();
    if (totalExp <= 0.0) {
        return {};
    }

    struct CatAgg {
        double total = 0.0;
        QString color = QStringLiteral("#64748b");
    };
    QMap<QString, CatAgg> map;

    for (const auto &t : m_transactions) {
        if (t.amount < 0.0 && t.type != QStringLiteral("transfer") && matchesDashboardDate(t.date)) {
            auto &entry = map[t.category];
            entry.total += std::abs(t.amount);
            if (!t.categoryColor.isEmpty()) {
                entry.color = t.categoryColor;
            }
        }
    }

    QVector<QPair<QString, CatAgg>> sorted;
    for (auto it = map.cbegin(); it != map.cend(); ++it) {
        sorted.append({it.key(), it.value()});
    }
    std::sort(sorted.begin(), sorted.end(), [](const auto &a, const auto &b) {
        return a.second.total > b.second.total;
    });

    QVariantList result;
    for (const auto &pair : sorted) {
        result.append(QVariantMap{
            {QStringLiteral("name"), pair.first},
            {QStringLiteral("amount"), pair.second.total},
            {QStringLiteral("percentage"), qRound((pair.second.total / totalExp) * 100.0)},
            {QStringLiteral("color"), pair.second.color},
        });
    }
    return result;
}

QVariantList TransactionModel::dashboardRecentTransactions() const
{
    QVariantList result;
    constexpr int kMaxRecent = 8;
    for (const auto &t : m_transactions) {
        if (!matchesDashboardDate(t.date)) {
            continue;
        }
        result.append(QVariantMap{
            {QStringLiteral("id"), t.id},
            {QStringLiteral("date"), t.date},
            {QStringLiteral("payee"), t.payee},
            {QStringLiteral("category"), t.category},
            {QStringLiteral("account"), t.account},
            {QStringLiteral("amount"), t.amount},
            {QStringLiteral("txType"), t.type},
        });
        if (result.size() >= kMaxRecent) {
            break;
        }
    }
    return result;
}

// --- TransactionFilterProxyModel ---

TransactionFilterProxyModel::TransactionFilterProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    setDynamicSortFilter(true);
}

void TransactionFilterProxyModel::setSourceModel(QAbstractItemModel *sourceModel)
{
    if (this->sourceModel()) {
        disconnect(this->sourceModel(), nullptr, this, nullptr);
    }
    QSortFilterProxyModel::setSourceModel(sourceModel);
    if (sourceModel) {
        connect(sourceModel, &QAbstractItemModel::modelReset, this, &TransactionFilterProxyModel::filterChanged);
        connect(sourceModel, &QAbstractItemModel::rowsInserted, this, &TransactionFilterProxyModel::filterChanged);
        connect(sourceModel, &QAbstractItemModel::rowsRemoved, this, &TransactionFilterProxyModel::filterChanged);
    }
}

QString TransactionFilterProxyModel::searchQuery() const { return m_searchQuery; }
void TransactionFilterProxyModel::setSearchQuery(const QString &q)
{
    if (m_searchQuery == q) return;
    applyFilterChange([&]() { m_searchQuery = q; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::activeFilter() const { return m_activeFilter; }
void TransactionFilterProxyModel::setActiveFilter(const QString &f)
{
    if (m_activeFilter == f) return;
    applyFilterChange([&]() { m_activeFilter = f; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::filterAccount() const { return m_filterAccount; }
void TransactionFilterProxyModel::setFilterAccount(const QString &acc)
{
    if (m_filterAccount == acc) return;
    applyFilterChange([&]() { m_filterAccount = acc; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::filterCategory() const { return m_filterCategory; }
void TransactionFilterProxyModel::setFilterCategory(const QString &cat)
{
    if (m_filterCategory == cat) return;
    applyFilterChange([&]() { m_filterCategory = cat; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::datePreset() const { return m_datePreset; }
void TransactionFilterProxyModel::setDatePreset(const QString &preset)
{
    if (m_datePreset == preset) return;
    applyFilterChange([&]() { m_datePreset = preset; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::customStartDate() const { return m_customStartDate; }
void TransactionFilterProxyModel::setCustomStartDate(const QString &d)
{
    if (m_customStartDate == d) return;
    applyFilterChange([&]() { m_customStartDate = d; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::customEndDate() const { return m_customEndDate; }
void TransactionFilterProxyModel::setCustomEndDate(const QString &d)
{
    if (m_customEndDate == d) return;
    applyFilterChange([&]() { m_customEndDate = d; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::minAmount() const { return m_minAmount; }
void TransactionFilterProxyModel::setMinAmount(const QString &v)
{
    if (m_minAmount == v) return;
    applyFilterChange([&]() { m_minAmount = v; });
    Q_EMIT filterChanged();
}

QString TransactionFilterProxyModel::maxAmount() const { return m_maxAmount; }
void TransactionFilterProxyModel::setMaxAmount(const QString &v)
{
    if (m_maxAmount == v) return;
    applyFilterChange([&]() { m_maxAmount = v; });
    Q_EMIT filterChanged();
}

int TransactionFilterProxyModel::activeFiltersCount() const
{
    int count = 0;
    if (!m_filterAccount.isEmpty()) ++count;
    if (!m_filterCategory.isEmpty()) ++count;
    if (m_datePreset != QStringLiteral("this_month")) ++count;
    if (!m_minAmount.isEmpty()) ++count;
    if (!m_maxAmount.isEmpty()) ++count;
    return count;
}

void TransactionFilterProxyModel::clearAllFilters()
{
    applyFilterChange([&]() {
        m_filterAccount.clear();
        m_filterCategory.clear();
        m_datePreset = QStringLiteral("this_month");
        m_customStartDate.clear();
        m_customEndDate.clear();
        m_minAmount.clear();
        m_maxAmount.clear();
    });
    Q_EMIT filterChanged();
}

void TransactionFilterProxyModel::sortByField(const QString &field, bool ascending)
{
    m_sortField = field;
    sort(0, ascending ? Qt::AscendingOrder : Qt::DescendingOrder);
}

void TransactionFilterProxyModel::onCategoryRenamed(const QString &oldName, const QString &newName, const QString &newColor)
{
    Q_UNUSED(newColor)
    const QString trimmedNew = newName.trimmed();
    if (oldName.trimmed().isEmpty() || trimmedNew.isEmpty()) {
        return;
    }

    bool changed = false;
    applyFilterChange([&]() {
        if (m_filterCategory.compare(oldName, Qt::CaseInsensitive) == 0) {
            m_filterCategory = trimmedNew;
            changed = true;
        }
        if (m_activeFilter.startsWith(QStringLiteral("category:"))
            && m_activeFilter.mid(9).compare(oldName, Qt::CaseInsensitive) == 0) {
            m_activeFilter = QStringLiteral("category:") + trimmedNew;
            changed = true;
        }
    });
    if (changed) {
        Q_EMIT filterChanged();
    }
}

void TransactionFilterProxyModel::onCategoryDeleted(const QString &oldName, const QString &reassignedTo)
{
    if (oldName.trimmed().isEmpty()) {
        return;
    }
    const QString trimmedTarget = reassignedTo.trimmed();

    bool changed = false;
    applyFilterChange([&]() {
        if (m_filterCategory.compare(oldName, Qt::CaseInsensitive) == 0) {
            m_filterCategory = trimmedTarget;
            changed = true;
        }
        if (m_activeFilter.startsWith(QStringLiteral("category:"))
            && m_activeFilter.mid(9).compare(oldName, Qt::CaseInsensitive) == 0) {
            m_activeFilter = trimmedTarget.isEmpty()
                ? QStringLiteral("all")
                : (QStringLiteral("category:") + trimmedTarget);
            changed = true;
        }
    });
    if (changed) {
        Q_EMIT filterChanged();
    }
}

bool TransactionFilterProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    Q_UNUSED(sourceParent)
    const auto *txModel = qobject_cast<const TransactionModel *>(sourceModel());
    if (!txModel || sourceRow < 0 || sourceRow >= txModel->items().size()) {
        return false;
    }
    const Transaction &t = txModel->items().at(sourceRow);

    // Active filter tab / sidebar smart filter
    if (m_activeFilter == QStringLiteral("expense") && t.type != QStringLiteral("expense")) return false;
    if (m_activeFilter == QStringLiteral("income") && t.type != QStringLiteral("income")) return false;
    if (m_activeFilter == QStringLiteral("transfer") && t.type != QStringLiteral("transfer")) return false;
    if (m_activeFilter == QStringLiteral("pending") && t.status != QStringLiteral("pending")) return false;
    if (m_activeFilter == QStringLiteral("cleared") && t.status != QStringLiteral("cleared")) return false;
    if (m_activeFilter == QStringLiteral("flagged") && t.status != QStringLiteral("flagged")) return false;
    if (m_activeFilter.startsWith(QStringLiteral("account:"))) {
        const QString targetAcc = m_activeFilter.mid(8);
        if (t.account != targetAcc && t.toAccount != targetAcc) return false;
    }
    if (m_activeFilter.startsWith(QStringLiteral("category:"))) {
        const QString targetCat = m_activeFilter.mid(9);
        if (t.category.compare(targetCat, Qt::CaseInsensitive) != 0) return false;
    }

    // Advanced filters
    if (!m_filterAccount.isEmpty() && t.account != m_filterAccount && t.toAccount != m_filterAccount) return false;
    if (!m_filterCategory.isEmpty() && t.category.compare(m_filterCategory, Qt::CaseInsensitive) != 0) return false;

    const double absAmt = std::abs(t.amount);
    if (!m_minAmount.isEmpty()) {
        bool ok = false;
        const double minVal = m_minAmount.toDouble(&ok);
        if (ok && absAmt < minVal) return false;
    }
    if (!m_maxAmount.isEmpty()) {
        bool ok = false;
        const double maxVal = m_maxAmount.toDouble(&ok);
        if (ok && absAmt > maxVal) return false;
    }

    if (!TransactionModel::matchesDateFilter(t.date, m_datePreset, m_customStartDate, m_customEndDate)) {
        return false;
    }

    // Search query
    const QString q = m_searchQuery.trimmed();
    if (!q.isEmpty()) {
        const bool match = t.payee.contains(q, Qt::CaseInsensitive)
            || t.category.contains(q, Qt::CaseInsensitive)
            || t.account.contains(q, Qt::CaseInsensitive)
            || t.toAccount.contains(q, Qt::CaseInsensitive)
            || t.notes.contains(q, Qt::CaseInsensitive);
        if (!match) return false;
    }

    return true;
}

bool TransactionFilterProxyModel::lessThan(const QModelIndex &left, const QModelIndex &right) const
{
    const auto *txModel = qobject_cast<const TransactionModel *>(sourceModel());
    if (txModel && left.row() >= 0 && left.row() < txModel->items().size()
        && right.row() >= 0 && right.row() < txModel->items().size()) {
        const Transaction &l = txModel->items().at(left.row());
        const Transaction &r = txModel->items().at(right.row());
        if (m_sortField == QStringLiteral("amount")) {
            return l.amount < r.amount;
        }
        if (m_sortField == QStringLiteral("payee")) {
            return l.payee.compare(r.payee, Qt::CaseInsensitive) < 0;
        }
        if (m_sortField == QStringLiteral("category")) {
            return l.category.compare(r.category, Qt::CaseInsensitive) < 0;
        }
        if (m_sortField == QStringLiteral("status")) {
            return l.status < r.status;
        }
        return l.date < r.date;
    }
    return left.data(TransactionModel::DateRole).toString() < right.data(TransactionModel::DateRole).toString();
}

} // namespace Finly
