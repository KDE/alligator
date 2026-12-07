// SPDX-FileCopyrightText: 2026 Anders Lund <anders@alweb.dk>
// SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as Components
import org.kde.kirigamiaddons.actions as KirigamiActions
import org.kde.alligator
import org.kde.ki18n

pragma ComponentBehavior: Bound

// Feed/group context actions

Components.ConvergentContextMenu {
    id: root
    property Feed feed
    property string groupName
    property bool isEntryList: false
    // for entrylist page, which handles refreshing internally.
    signal refreshing()

    headerContentItem: Kirigami.Heading {
        text: feed ? feed.name : groupName ? KI18n.i18n("Group: ") + groupName : KI18n.i18n("All Feeds")
    }

    actions: [
        Kirigami.Action {
            text: KI18n.i18nc("@action", "Refresh")
            icon.name: "view-refresh"
            onTriggered: {
                if (root.isEntryList) {
                    root.refreshing();
                }
                else {
                    if (root.feed) { root.feed.refresh() }
                    else if (root.groupName) { Fetcher.fetchGroup(root.groupName) }
                    else { Fetcher.fetchAll() }
                }
                root.destroy();
            }
        },
        Kirigami.Action {
            text: KI18n.i18nc("@action", "Mark all as read")
            icon.name: "mail-mark-read"
            onTriggered: {
                if (feed) { Database.setFeedRead(root.feed.url, true) }
                else if (root.groupName) { Database.setGroupRead(root.groupName, true) }
                else { Database.setAllRead(true) }
                root.destroy()
            }
        },
        Kirigami.Action {
            text: KI18n.i18nc("@action", "Edit")
            icon.name: "document-edit"
            visible: root.feed
            onTriggered: {
                const dialogComponent = Qt.createComponent("org.kde.alligator", "EditFeedDialog");
                const dialog = dialogComponent.createObject(root,{
                    feed: root.feed
                }) as Kirigami.Dialog;
                dialog.accepted.connect(()=> {dialog.destroy()})
                dialog.rejected.connect(()=> {dialog.destroy()})
                dialog.open();

            }
        },
        Kirigami.Action {
            text: KI18n.i18nc("@action", "Set as Defatult Group")
            icon.name: "emblem-default-symbolic"
            visible: root.groupName && root.groupName != Database.defaultGroup()
            onTriggered: {
                Database.setDefaultGroup(root.groupName)
                root.destroy();
            }
        },
        Kirigami.Action {
            text: KI18n.i18nc("@action", "Remove")
            icon.name: "delete"
            visible: root.feed || root.groupName
            onTriggered: {
                if (root.feed) { feedsModel.removeFeed(root.feed.url); }
                else if (root.groupName) { Database.removeFeedGroup(root.groupName) }
                root.destroy();
            }
        },
        Kirigami.Action {
            text: KI18n.i18nc("@action", "View details")
            icon.name: "help-about-symbolic"
            visible: feed
            onTriggered: {
                pageStack.push(Qt.resolvedUrl("FeedDetailsPage.qml"), {
                    feed: root.feed

                });
                if (Kirigami.Settings.isMobile) {
                    applicationWindow().globalDrawer.close();
                }
                root.destroy();
            }
        }
    ]
}
