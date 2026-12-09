import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../services"
import "../../lib/notifications.js" as NotificationLib
import "."

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested

    readonly property real uiScale: Theme.barScale / 1.25
    readonly property int animationDuration: Config.notifications.animationDuration
    property var expandedGroups: ({})
    property double nowTick: Date.now()

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-notification-center"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    visible: opened

    onOpenedChanged: {
        if (root.opened)
            root.nowTick = Date.now();
    }

    function expandedKey(key) {
        // Prefix external app names so keys such as "__proto__" cannot touch
        // the object prototype.
        return "group:" + key;
    }

    function isExpanded(key) {
        const expandedKeyValue = root.expandedKey(key);
        if (!Object.prototype.hasOwnProperty.call(root.expandedGroups, expandedKeyValue))
            return true;
        return root.expandedGroups[expandedKeyValue] === true;
    }

    function toggleGroup(key) {
        const next = Object.assign({}, root.expandedGroups);
        next[root.expandedKey(key)] = !root.isExpanded(key);
        root.expandedGroups = next;
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.opened
        onTriggered: root.nowTick = Date.now()
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened
        opacity: root.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Keys.onEscapePressed: event => {
            root.closeRequested();
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card

            anchors.centerIn: parent

            width: Math.min(480, parent.width * 0.9)
            height: Math.min(560, parent.height * 0.85)
            radius: Math.round(18 * root.uiScale)
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: contentColumn
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    spacing: 8

                    Text {
                        text: "Notifications"
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: Theme.fontXl
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 26
                        Layout.alignment: Qt.AlignVCenter
                        radius: 13
                        color: Notifs.dnd ? Theme.alpha(Theme.red, 0.22) : Theme.alpha(Theme.text, 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: Notifs.dnd ? "DND on" : "DND off"
                            color: Notifs.dnd ? Theme.red : Theme.alpha(Theme.text, 0.75)
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.toggleDnd()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 26
                        Layout.alignment: Qt.AlignVCenter
                        radius: 13
                        color: clearMouse.containsMouse ? Theme.alpha(Theme.red, 0.28) : Theme.alpha(Theme.red, 0.18)

                        Text {
                            anchors.centerIn: parent
                            text: "Clear all"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.dismissAll()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.pillBorder
                }

                ListView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: Notifs.groups
                    boundsBehavior: Flickable.StopAtBounds

                    add: Transition {
                        NumberAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: root.animationDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    remove: Transition {
                        NumberAnimation {
                            property: "opacity"
                            to: 0
                            duration: root.animationDuration
                            easing.type: Easing.InCubic
                        }
                    }

                    displaced: Transition {
                        NumberAnimation {
                            properties: "y"
                            duration: root.animationDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    delegate: Item {
                        id: groupItem
                        required property var modelData

                        readonly property bool expanded: root.isExpanded(modelData.key)

                        width: historyList.width
                        height: groupColumn.implicitHeight

                        Column {
                            id: groupColumn
                            width: parent.width
                            spacing: 6

                            Rectangle {
                                id: groupHeader
                                width: parent.width
                                height: Math.round(40 * root.uiScale)
                                radius: Math.round(10 * root.uiScale)
                                color: groupHover.hovered ? Theme.alpha(Theme.text, 0.08) : Theme.alpha(Theme.text, 0.04)
                                border.width: groupItem.modelData.hasCritical ? 1 : 0
                                border.color: Theme.red

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 100
                                    }
                                }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: Math.round(10 * root.uiScale)
                                        rightMargin: Math.round(8 * root.uiScale)
                                    }
                                    spacing: Math.round(8 * root.uiScale)

                                    Text {
                                        text: groupItem.expanded ? "▾" : "▸"
                                        color: Theme.alpha(Theme.text, 0.55)
                                        font.pixelSize: Theme.fontSm
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    IconImage {
                                        visible: String(groupItem.modelData.appIcon || "").length > 0
                                        Layout.preferredWidth: Math.round(16 * root.uiScale)
                                        Layout.preferredHeight: Math.round(16 * root.uiScale)
                                        source: IconSource.resolve(groupItem.modelData.appIcon)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        text: groupItem.modelData.appName
                                        color: Theme.text
                                        font.family: "Noto Sans"
                                        font.pixelSize: Theme.fontSm
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: groupItem.modelData.count > 1 ? groupItem.modelData.count + " items" : ""
                                        color: Theme.alpha(Theme.text, 0.5)
                                        font.family: "Noto Sans"
                                        font.pixelSize: Theme.fontXs
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: NotificationLib.formatTimestamp(groupItem.modelData.latest, root.nowTick)
                                        color: Theme.alpha(Theme.text, 0.45)
                                        font.family: "Noto Sans"
                                        font.pixelSize: Theme.fontXs
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: Math.round(24 * root.uiScale)
                                        Layout.preferredHeight: Math.round(24 * root.uiScale)
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: width / 2
                                        color: groupCloseHover.hovered ? Theme.alpha(Theme.red, 0.28) : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "×"
                                            color: Theme.alpha(Theme.text, 0.6)
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                        }

                                        HoverHandler {
                                            id: groupCloseHover
                                        }

                                        TapHandler {
                                            onTapped: Notifs.dismissGroup(groupItem.modelData.key)
                                        }
                                    }
                                }

                                HoverHandler {
                                    id: groupHover
                                }

                                TapHandler {
                                    onTapped: root.toggleGroup(groupItem.modelData.key)
                                }
                            }

                            Item {
                                id: bodyClip
                                width: parent.width
                                height: groupItem.expanded ? bodyList.contentHeight : 0
                                clip: true

                                Behavior on height {
                                    NumberAnimation {
                                        duration: root.animationDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                ListView {
                                    id: bodyList
                                    width: parent.width
                                    height: contentHeight
                                    interactive: false
                                    boundsBehavior: Flickable.StopAtBounds
                                    spacing: 6
                                    model: groupItem.modelData.entries

                                    add: Transition {
                                        NumberAnimation {
                                            property: "opacity"
                                            from: 0
                                            to: 1
                                            duration: root.animationDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    remove: Transition {
                                        NumberAnimation {
                                            property: "opacity"
                                            to: 0
                                            duration: root.animationDuration
                                            easing.type: Easing.InCubic
                                        }
                                    }

                                    displaced: Transition {
                                        NumberAnimation {
                                            properties: "y"
                                            duration: root.animationDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    delegate: NotificationCard {
                                        required property var modelData

                                        width: bodyList.width
                                        notification: modelData
                                        elevated: false
                                        showClose: true
                                        showTimestamp: true
                                        maxBodyLines: 4
                                        now: root.nowTick

                                        onDismissed: Notifs.dismissById(modelData.id)
                                        onDefaultActivated: Notifs.activate(modelData.id)
                                        onActionActivated: identifier => Notifs.invokeAction(modelData.id, identifier)
                                        onHoverChanged: hovered => {
                                            if (hovered)
                                                Notifs.pauseExpiry(modelData.id);
                                            else
                                                Notifs.resumeExpiry(modelData.id);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: Notifs.history.length === 0
                text: "No notifications"
                color: Theme.alpha(Theme.text, 0.4)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontSm
            }
        }
    }
}
