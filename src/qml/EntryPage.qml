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

    property var sourceEntries: null
    property var entryIds: []
    property string initialEntryId

    EntriesProxyModel {
        id: entriesModel
        sourceModel: page.sourceEntries
        entryIds: page.entryIds
        sortOldestFirst: AlligatorSettings.oldestFirst
    }

    Component.onCompleted: {
        articleList.currentIndex = entriesModel.indexOfId(page.initialEntryId);
        articleList.positionViewAtIndex(articleList.currentIndex, ListView.Beginning);
    }

    readonly property var currentEntry: (entriesModel
            && articleList.currentIndex >= 0
            && articleList.currentIndex < entriesModel.rowCount())
        ? entriesModel.get(articleList.currentIndex)
        : null

    readonly property string feedTitle:  currentEntry ? currentEntry.feedTitle : ""
    readonly property string entryTitle: currentEntry ? currentEntry.title : ""
    readonly property string content:    currentEntry ? currentEntry.content : ""
    readonly property string entryId:    currentEntry ? currentEntry.id : ""
    readonly property string baseUrl:    currentEntry ? currentEntry.baseUrl : ""
    readonly property string link:       currentEntry ? currentEntry.link : ""

    property bool favorite: false
    property bool read: false

    title: feedTitle

    onCurrentEntryChanged: {
        if (!currentEntry) {
            return;
        }
        page.favorite = currentEntry.favorite;
        page.read = currentEntry.read;
        if (!currentEntry.read) {
            Database.setRead(currentEntry.id, true);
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
        model: entriesModel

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

                TextEdit {
                    id: contentText

                    readOnly: true
                    selectByMouse: true
                    activeFocusOnTab: false
                    color: Kirigami.Theme.textColor
                    selectedTextColor: Kirigami.Theme.highlightedTextColor
                    selectionColor: Kirigami.Theme.highlightColor
                    text: delegateContentHelper.adjustedContent(layout.width, font.pixelSize, articleScrollView.content)
                    baseUrl: articleScrollView.link
                    textFormat: Text.RichText
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    onLinkActivated: url => delegateContentHelper.openLink(url, articleScrollView.baseUrl)
                    font.pointSize: !(AlligatorSettings.articleFontUseSystem) ? AlligatorSettings.articleFontSize : Kirigami.Theme.defaultFont.pointSize

                    Accessible.role: Accessible.StaticText
                    Accessible.selectableText: true
                    Accessible.editable: false

                    HoverHandler {
                        cursorShape: contentText.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
                    }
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
