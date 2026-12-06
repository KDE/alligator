/*
 * SPDX-FileCopyrightText: 2021 Dimitris Kardarakos <dimkard@posteo.net>
 * SPDX-FileCopyrightText: 2026 Giuseppe Calà <giuseppe.cala@mailbox.org>
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#include "entriesproxymodel.h"
#include "database.h"
#include "entriesmodel.h"

EntriesProxyModel::EntriesProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
    , m_onlyUnread(false)
    , m_onlyFavorite(false)
    , m_sortOldestFirst(false)
{
    connect(&Database::instance(), &Database::entryReadChanged, this, [this]() {
        slotInvalidateFilter();
    });
    connect(&Database::instance(), &Database::feedReadChanged, this, [this]() {
        slotInvalidateFilter();
    });
    connect(&Database::instance(), &Database::entryFavoriteChanged, this, [this]() {
        slotInvalidateFilter();
    });
}

EntriesProxyModel::~EntriesProxyModel()
{
}

void EntriesProxyModel::slotInvalidateFilter()
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    beginFilterChange();
    endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
    invalidateFilter();
#endif
}

void EntriesProxyModel::setOnlyUnread(bool onlyUnread)
{
    if (m_onlyUnread != onlyUnread) {
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
        beginFilterChange();
#endif
        m_onlyUnread = onlyUnread;
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
        endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
        invalidateFilter();
#endif
        Q_EMIT onlyUnreadChanged();
    }
}

void EntriesProxyModel::setOnlyFavorite(bool onlyFavorite)
{
    if (m_onlyFavorite == onlyFavorite) {
        return;
    }

#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    beginFilterChange();
#endif
    m_onlyFavorite = onlyFavorite;
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
    invalidateFilter();
#endif
    Q_EMIT onlyFavoriteChanged();
}

bool EntriesProxyModel::onlyFavorite() const
{
    return m_onlyFavorite;
}

bool EntriesProxyModel::onlyUnread() const
{
    return m_onlyUnread;
}

QVariantMap EntriesProxyModel::get(int row) const
{
    QVariantMap result;
    const auto idx = index(row, 0);
    if (!idx.isValid()) {
        return result;
    }
    const auto roles = roleNames();
    for (auto it = roles.begin(); it != roles.end(); ++it) {
        result[QString::fromUtf8(it.value())] = data(idx, it.key());
    }
    return result;
}

int EntriesProxyModel::indexOfId(const QString &entryId) const
{
    for (int i = 0; i < rowCount(); ++i) {
        if (data(index(i, 0), EntriesModel::IdRole).toString() == entryId) {
            return i;
        }
    }
    return -1;
}

QStringList EntriesProxyModel::ids() const
{
    QStringList result;
    result.reserve(rowCount());
    for (int i = 0; i < rowCount(); ++i) {
        result << data(index(i, 0), EntriesModel::IdRole).toString();
    }
    return result;
}

QStringList EntriesProxyModel::entryIds() const
{
    return m_entryIds;
}

void EntriesProxyModel::setEntryIds(const QStringList &entryIds)
{
    if (m_entryIds == entryIds) {
        return;
    }

#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    beginFilterChange();
#endif
    m_entryIds = entryIds;
    m_entryIdSet = QSet<QString>(entryIds.cbegin(), entryIds.cend());
#if QT_VERSION >= QT_VERSION_CHECK(6, 10, 0)
    endFilterChange(QSortFilterProxyModel::Direction::Rows);
#else
    invalidateFilter();
#endif
    Q_EMIT entryIdsChanged();
}

bool EntriesProxyModel::sortOldestFirst() const
{
    return m_sortOldestFirst;
}

void EntriesProxyModel::setSortOldestFirst(bool oldestFirst)
{
    if (m_sortOldestFirst == oldestFirst) {
        return;
    }
    m_sortOldestFirst = oldestFirst;
    sort(0, m_sortOldestFirst ? Qt::AscendingOrder : Qt::DescendingOrder);
    Q_EMIT sortOldestFirstChanged();
}

bool EntriesProxyModel::lessThan(const QModelIndex &left, const QModelIndex &right) const
{
    const auto leftDate = sourceModel()->data(left, EntriesModel::UpdatedRole).toDateTime();
    const auto rightDate = sourceModel()->data(right, EntriesModel::UpdatedRole).toDateTime();
    return leftDate < rightDate;
}

bool EntriesProxyModel::filterAcceptsRow(int source_row, const QModelIndex &source_parent) const
{
    const auto idx = sourceModel()->index(source_row, 0, source_parent);

    if (!QSortFilterProxyModel::filterAcceptsRow(source_row, source_parent)) {
        return false;
    }

    if (!m_entryIdSet.isEmpty()) {
        return m_entryIdSet.contains(idx.data(EntriesModel::IdRole).toString());
    }

    if (m_onlyUnread) {
        return !idx.data(EntriesModel::ReadRole).value<bool>();
    }

    if (m_onlyFavorite) {
        return idx.data(EntriesModel::FavoritesRole).value<bool>();
    }

    return true;
}
