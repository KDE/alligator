/**
 * SPDX-FileCopyrightText: 2020 Tobias Fella <tobias.fella@kde.org>
 * SPDX-FileCopyrightText: 2026 Giuseppe Calà <giuseppe.cala@mailbox.org>
 *
 * SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import org.kde.alligator

Kirigami.Page {
    id: page

    property string feedTitle
    property string entryTitle
    property string content
    property string entryId
    property string baseUrl
    property string link
    property bool favorite

    property var entriesModel: null
    property int currentIndex: -1
    property bool read: false

    title: feedTitle

    function syncFromModel(idx) {
        if (!entriesModel || idx < 0 || idx >= entriesModel.rowCount())
            return;
        const entry = entriesModel.get(idx);
        page.feedTitle = entry.feedTitle;
        page.entryId = entry.id;
        page.entryTitle = entry.title;
        page.baseUrl = entry.baseUrl;
        page.link = entry.link;
        page.favorite = entry.favorite;
        page.read = entry.read;
        page.content = entry.content;
        page.currentIndex = idx;
        if (!entry.read) {
            Database.setRead(entry.id, true);
            page.read = true;
        }
    }

    onEntriesModelChanged: {
        if (entriesModel && currentIndex >= 0 && articleList.currentIndex !== currentIndex) {
            articleList.currentIndex = currentIndex;
        }
    }

    onCurrentIndexChanged: {
        if (entriesModel && articleList.currentIndex !== currentIndex) {
            articleList.currentIndex = currentIndex;
        }
    }

    onEntryIdChanged: {
        if (!page.read) {
            Database.setRead(page.entryId, true);
            page.read = true;
        }
    }

    background: Rectangle {
        color: Kirigami.Theme.backgroundColor
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        Kirigami.Theme.inherit: false
    }

    ListView {
        id: articleList
        anchors.fill: parent
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: page.entriesModel

        onCurrentIndexChanged: {
            page.syncFromModel(currentIndex);
        }

        delegate: Controls.ScrollView {
            id: articleScrollView

            required property string title
            required property string content
            required property string link
            required property string baseUrl

            width: articleList.width
            height: articleList.height
            clip: true
            contentWidth: availableWidth

            ContentHelper { id: delegateContentHelper }

            ColumnLayout {
                id: layout
                width: articleScrollView.availableWidth

                Kirigami.SelectableLabel {
                    text: articleScrollView.title
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.35
                }

                Kirigami.SelectableLabel {
                    text: delegateContentHelper.adjustedContent(layout.width, font.pixelSize, articleScrollView.content)
                    baseUrl: articleScrollView.link
                    textFormat: Text.RichText
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    onLinkActivated: url => delegateContentHelper.openLink(url, articleScrollView.baseUrl)
                    font.pointSize: !(AlligatorSettings.articleFontUseSystem) ? AlligatorSettings.articleFontSize : Kirigami.Theme.defaultFont.pointSize
                }
            }
        }
    }

    actions: [
        Kirigami.Action {
            text: i18n("Open in Browser")
            icon.name: "globe"
            onTriggered: Qt.openUrlExternally(page.link)
        },
        Kirigami.Action {
            text: page.read ? i18nc("@action:button", "Mark as Unread") : i18nc("@action:button", "Mark as Read")
            icon.name: page.read ? "mail-mark-unread" : "mail-mark-read"
            onTriggered: {
                Database.setRead(page.entryId, !page.read);
                page.read = !page.read;
            }
        },
        Kirigami.Action {
            text: page.favorite ? i18nc("@action:button", "Remove from Favorites") : i18nc("@action:button", "Add to Favorites")
            icon.name: page.favorite ? "bookmarks-bookmarked" : "bookmarks"
            onTriggered: {
                Database.setFavorite(page.entryId, !page.favorite);
                page.favorite = !page.favorite;
            }
        },
        Kirigami.Action {
            text: i18nc("@action:inmenu", "Copy Link")
            icon.name: "edit-copy-symbolic"
            onTriggered: Clipboard.copy(page.link)
        }
    ]
}
