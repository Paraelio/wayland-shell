import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications 
import "../../services"
import Quickshell.Widgets
PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-notification-center"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.OnDemand
                                : WlrKeyboardFocus.None

    visible: opened

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened
        opacity: root.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        Keys.onEscapePressed: (event) => {
            root.closeRequested()
            event.accepted = true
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
            radius: 18
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            MouseArea { anchors.fill: parent }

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

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: 74
                        Layout.preferredHeight: 26
                        Layout.alignment: Qt.AlignVCenter
                        radius: 13
                        color: Notifs.dnd
                               ? Theme.alpha(Theme.red, 0.22)
                               : Theme.alpha(Theme.text, 0.08)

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
                        Layout.preferredWidth: 62
                        Layout.preferredHeight: 26
                        Layout.alignment: Qt.AlignVCenter
                        radius: 13
                        color: clearMouse.containsMouse
                               ? Theme.alpha(Theme.red, 0.28)
                               : Theme.alpha(Theme.red, 0.18)

                        Text {
                            anchors.centerIn: parent
                            text: "Clear"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifs.clearHistory()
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
                    spacing: 6
                    model: Notifs.history
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        required property var modelData

                        width: historyList.width
                        height: entryColumn.implicitHeight + 18
                        radius: 10
                        color: Theme.alpha(Theme.text, 0.05)
                        border.width: modelData.urgency === NotificationUrgency.Critical ? 1 : 0
                        border.color: Theme.red
                        TapHandler {
                            onTapped: Notifs.dismissById(modelData.id)
                        }
                        Column {
                            id: entryColumn
                            anchors { fill: parent; margins: 10 }
                            spacing: 3

                            Row {
                                spacing: 6

                                IconImage {
                                    width: 16
                                    height: 16
                                    source: IconSource.resolve(modelData.appIcon)
                                    implicitSize: 16
                                }

                                Text {
                                    text: modelData.appName
                                    color: Theme.alpha(Theme.text, 0.55)
                                    font.family: "Noto Sans"
                                    font.pixelSize: Theme.fontXs
                                }
                            }

                            Text {
                                width: parent.width
                                text: modelData.summary
                                color: Theme.text
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.fontSm
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: modelData.body
                                color: Theme.alpha(Theme.text, 0.7)
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.fontXs
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                visible: text.length > 0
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
    }
}