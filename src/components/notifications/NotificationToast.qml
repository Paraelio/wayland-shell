import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick.Effects
import "../../services"

Rectangle {
    id: root

    property var notification: null

    width: 340
    height: mainColumn.implicitHeight + 24
    radius: 16
    color: Theme.pill
    border.width: 2
    border.color: Theme.pillBorder 

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.8
        shadowColor: Qt.rgba(0, 0, 0, 0.6)
        shadowVerticalOffset: 8
    }

    Column {
        id: mainColumn
        anchors { fill: parent; margins: 12 }
        spacing: 8
        Image {
            id: normalImage
            width: parent.width
            height: visible ? 160 : 0
            visible: status === Image.Ready
            source: root.notification?.image || ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: normalMask
            }
        }
        Rectangle {
            id: normalMask
            anchors.fill: normalImage
            radius: 12
            visible: false
            layer.enabled: true
        }

        Row {
            width: parent.width
            spacing: 12

            Column {
                width: parent.width
                spacing: 6

                Row {
                    width: parent.width
                    spacing: 8

                    IconImage {
                        width: 16
                        height: 16
                        source: IconSource.resolve(root.notification?.appIcon)
                        visible: source.toString().length > 0
                    }

                    Text {
                        text: root.notification?.appName || "Notificação"
                        color: Theme.alpha(Theme.text, 0.7)
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    width: parent.width
                    text: root.notification?.summary || ""
                    color: Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    visible: text.length > 0
                }

                // Corpo
                Text {
                    width: parent.width
                    text: root.notification?.body || ""
                    color: Theme.alpha(Theme.text, 0.8)
                    font.family: "Noto Sans"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    visible: text.length > 0
                }
            }
        }
    }

    // Botão "X" para fechar
    Rectangle {
        anchors { top: parent.top; right: parent.right; margins: 8 }
        width: 24
        height: 24
        radius: 12
        color: closeHover.hovered ? Theme.alpha(Theme.text, 0.2) : "transparent"
        z: 10

        Text {
            anchors.centerIn: parent
            text: "×"
            color: Theme.alpha(Theme.text, 0.6)
            font.pixelSize: 16
        }

        HoverHandler { id: closeHover }
        TapHandler {
            onTapped: {
                if (root.notification) root.notification.dismiss()
            }
        }
    }

    // Clique no card fecha
    TapHandler {
        onTapped: {
            if (root.notification) root.notification.dismiss()
        }
    }

    // Auto-dismiss (8s)
    Timer {
        interval: 8000
        running: root.notification !== null
        onTriggered: {
            if (root.notification) root.notification.expire()
        }
    }
}