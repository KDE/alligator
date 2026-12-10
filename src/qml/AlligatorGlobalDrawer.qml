/**
 * SPDX-FileCopyrightText: 2026 Giuseppe Calà <giuseppe.cala@mailbox.org>
 * SPDX-FileCopyrightText: 2022 Devin Lin <devin@kde.org>
 * SPDX-FileCopyrightText: 2021 Dimitris Kardarakos <dimkard@posteo.net>
 * SPDX-FileCopyrightText: 2020 Tobias Fella <tobias.fella@kde.org>
 *
 * SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.delegates as Delegates
import org.kde.kirigamiaddons.components as Components
import org.kde.kirigamiaddons.actions as KirigamiActions

import org.kde.alligator

Kirigami.GlobalDrawer {
    id: root

    property var entriesPage
    property var feedsPage
    required property FeedsModel feedsModel

    modal: applicationWindow().width < Kirigami.Units.gridUnit * 40

    height: applicationWindow().height
    width: AlligatorSettings.sidebarCollapsed ? Kirigami.Units.iconSizes.medium + Kirigami.Units.mediumSpacing*2 : Kirigami.Units.gridUnit * 15


    Behavior on width {
        NumberAnimation {
            easing.type: Easing.InOutExpo
            duration: Kirigami.Units.veryLongDuration
        }
    }

    leftPadding: parent.SafeArea.margins.left
    rightPadding: parent.SafeArea.margins.right
    topPadding: parent.SafeArea.margins.top
    bottomPadding: parent.SafeArea.margins.bottom

    Kirigami.Theme.colorSet: Kirigami.Theme.View
    Kirigami.Theme.inherit: false

    contentItem: ColumnLayout {
        spacing: 0

        Controls.ToolBar {
            Layout.fillWidth: true
            implicitHeight: applicationWindow().pageStack.globalToolBar.preferredHeight

            Item {
                anchors.fill: parent
                Kirigami.Heading {
                    level: 1
                    text: i18n("Alligator")
                    anchors.left: parent.left
                    anchors.leftMargin: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: AlligatorSettings.sidebarCollapsed ? 0 : 1

                    Behavior on opacity {
                        NumberAnimation {
                            easing.type: Easing.InOutQuad
                            duration: Kirigami.Units.shortDuration
                        }
                    }
                }
            }
        }

        ListView {
            id: listView
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.topMargin: Math.round(Kirigami.Units.smallSpacing / 2)
            Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing / 2)

            clip: true

            // stop list highlight
            currentIndex: -1
            onCurrentIndexChanged: {
                if (currentIndex != -1) {
                    currentIndex = -1;
                }
            }

            Controls.ButtonGroup {
                id: pageButtonGroup
            }

            header: Delegates.RoundedItemDelegate {
                id: allFeedsItem
                Controls.ButtonGroup.group: pageButtonGroup
                text: AlligatorSettings.sidebarCollapsed ? "" : i18n("All Feeds")
                icon.name: "rss"
                checkable: true
                checked: true
                onClicked: {
                    pageStack.clear();
                    pageStack.push(root.entriesPage);
                    checked = true;
                    if (root.modal) {
                        root.close();
                    }
                }
                Controls.ToolTip.visible: hovered && AlligatorSettings.sidebarCollapsed
                Controls.ToolTip.text: i18n("All Feeds")
                Controls.ToolTip.delay: Kirigami.Units.toolTipDelay
            }

            section {
                property: "feed.groupName"
                criteria: ViewSection.FullString
                delegate: Kirigami.ListSectionHeader {
                    label: section
                    // opacity: AlligatorSettings.sidebarCollapsed ? 0 : 1

                    width: parent.width
                    checkable: true
                    onClicked: {
                        pageStack.layers.clear();
                        pageStack.clear();
                        pageStack.push(Qt.resolvedUrl("EntryListPage.qml"), {
                            feed: null,
                            groupName: section
                        });
                        checked = true;
                        if (root.modal) {
                            root.close();
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            easing.type: Easing.InOutQuad
                            duration: Kirigami.Units.shortDuration
                        }
                    }
                    function showContextMenu(group) {
                        const contextMenuComponent = Qt.createComponent("org.kde.alligator", "ContextMenu");
                        const menu = contextMenuComponent.createObject(applicationWindow().overlay, {
                            groupName: group
                        });
                        menu.popup();
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.TouchScreen
                        onLongPressed: showContextMenu(label)
                    }
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                        acceptedButtons: Qt.RightButton
                        onTapped: showContextMenu(label)
                    }
                    Controls.ToolButton {
                        id: menuButton
                        icon.name: "overflow-menu"
                        onClicked: {
                            showContextMenu(label);
                        }
                        opacity: !root.collapsed && (Kirigami.Settings.isMobile || hovered) ? 1  : 0
                        enabled: opacity == 1
                    }
                }
            }

            model: FeedsProxyModel {
                id: proxyModel
                groupName: ""
                sourceModel: root.feedsModel
            }

            delegate: Delegates.RoundedItemDelegate {
                id: feedDelegate
                required property Feed feed

                Controls.ButtonGroup.group: pageButtonGroup
                checkable: true
                onClicked: {

                    pageStack.layers.clear();
                    pageStack.clear();
                    pageStack.push(Qt.resolvedUrl("EntryListPage.qml"), {
                        feed: feed
                    });
                    checked: true
                    if (root.modal) {
                        root.close();
                    }
                }
                function showContextMenu(feed) {
                    const contextMenuComponent = Qt.createComponent("org.kde.alligator", "ContextMenu");
                    const menu = contextMenuComponent.createObject(applicationWindow().overlay, {
                        feed: feed
                    });
                    menu.popup();
                }
                TapHandler {
                    acceptedDevices: PointerDevice.TouchScreen
                    onLongPressed: showContextMenu(feed)
                }
                TapHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                    acceptedButtons: Qt.RightButton
                    onTapped: showContextMenu(feed)
                }
                contentItem: RowLayout {
                    Layout.preferredHeight: implicitHeight + 2*Kirigami.Units.mediumSpacing
                    Kirigami.Icon {
                        id: icon
                        source: feed.refreshing ? "view-refresh" : feed.image === "" ? "rss" : Fetcher.image(feed.image)
                    }
                    Controls.Label {
                        id: label
                        Layout.fillWidth: true
                        text: feed.displayName || feed.name
                        elide: Text.ElideRight
                    }
                    Controls.ToolButton {
                        id: contextMenuButton
                        icon.name: "overflow-menu"
                        onClicked: {
                            showContextMenu(feed);
                        }
                        opacity: !root.collapsed && (Kirigami.Settings.isMobile || feedDelegate.hovered) ? 1  : 0
                        enabled: opacity == 1
                    }
                    Kirigami.Badge {
                        visible: !AlligatorSettings.sidebarCollapsed && feedDelegate.feed.unreadEntryCount > 0
                        text: feedDelegate.feed.unreadEntryCount
                        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                    }
                }
                Controls.ToolTip.visible: hovered && AlligatorSettings.sidebarCollapsed
                Controls.ToolTip.text: feed.displayName || feed.name
                Controls.ToolTip.delay: Kirigami.Units.toolTipDelay

                // contentItem: RowLayout {
                //     spacing: Kirigami.Units.smallSpacing
                //
                //     Delegates.DefaultContentItem {
                //         itemDelegate: feedDelegate
                //         Layout.fillWidth: true
                //     }
                //
                //     Kirigami.Badge {
                //         visible: !AlligatorSettings.sidebarCollapsed && feedDelegate.feed.unreadEntryCount > 0
                //         text: feedDelegate.feed.unreadEntryCount
                //         Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                //     }
                // }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
        }

        Delegates.RoundedItemDelegate {
            Layout.fillWidth: true
            Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing / 2)
            text: AlligatorSettings.sidebarCollapsed ? "" : i18n("Add feed")
            icon.name: "list-add-symbolic"
            onClicked: {
                const dialogComponent = Qt.createComponent("org.kde.alligator", "AddFeedDialog");
                const dialog = dialogComponent.createObject(root) as Kirigami.PromptDialog;
                dialog.accepted.connect(()=> {dialog.destroy()})
                dialog.rejected.connect(()=> {dialog.destroy()})
                dialog.open();
            }

        }

        Delegates.RoundedItemDelegate {
            Layout.fillWidth: true
            Layout.topMargin: Math.round(Kirigami.Units.smallSpacing / 2)
            text: AlligatorSettings.sidebarCollapsed ? "" : i18n("Settings")
            icon.name: "settings-configure"
            onClicked: {
                pageStack.layers.clear();
                pageStack.clear();
                pageStack.push(Qt.resolvedUrl("SettingsPage.qml"));
                if (root.modal) {
                    root.close();
                }
            }
        }

        Delegates.RoundedItemDelegate {
            Layout.fillWidth: true
            Layout.bottomMargin: Math.round(Kirigami.Units.smallSpacing / 2)
            text: AlligatorSettings.sidebarCollapsed ? "" : i18n("About")
            icon.name: "documentinfo"
            onClicked: {
                pageStack.layers.clear();
                pageStack.clear();
                pageStack.push(aboutPage);
                if (root.modal) {
                    root.close();
                }
            }
        }
    }
}
