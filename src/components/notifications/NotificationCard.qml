import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Notifications
import Quickshell.Widgets
import "../../services"
import "../../lib/notifications.js" as NotificationLib

// Shared notification body used by the toast stack and the notification
// center. The layout adapts to the payload: plain text, a square avatar, a
// wide content image, and interactive actions. It deliberately contains no
// application-specific rules.
Rectangle {
    id: root

    property var notification: null
    property bool elevated: true
    property bool showClose: true
    property bool showTimestamp: false
    property int maxBodyLines: 3
    property double now: Date.now()

    signal dismissed
    signal defaultActivated
    signal actionActivated(string identifier)
    signal hoverChanged(bool hovered)

    readonly property var payload: notification || ({})
    readonly property var visibleActions: NotificationLib.nonDefaultActions(payload.actions)
    readonly property bool critical: payload.urgency === NotificationUrgency.Critical
    readonly property bool hasImage: String(payload.image || "").length > 0
    readonly property real uiScale: Theme.barScale / 1.25
    readonly property int padding: Math.round(12 * uiScale)
    readonly property int closeReserve: showClose ? Math.round(26 * uiScale) : 0

    // Avatar vs. content image is decided by geometry, never by the sender.
    // A roughly square image reads as a profile picture; anything else is
    // rendered as a content banner.
    readonly property bool imageReady: imageMeasure.status === Image.Ready
    readonly property bool avatarImage: imageReady && imageMeasure.implicitWidth > 0 && imageMeasure.implicitHeight > 0 && imageMeasure.implicitWidth / imageMeasure.implicitHeight > 0.8 && imageMeasure.implicitWidth / imageMeasure.implicitHeight < 1.25
    readonly property bool hasBanner: hasImage && imageReady && !avatarImage
    readonly property string appIconSource: IconSource.resolve(payload.appIcon)

    implicitWidth: Math.round(340 * uiScale)
    implicitHeight: mainColumn.implicitHeight + padding * 2
    height: implicitHeight
    radius: Math.round(16 * uiScale)
    color: elevated ? Theme.pill : (cardHover.hovered ? Theme.alpha(Theme.text, 0.07) : Theme.alpha(Theme.text, 0.05))
    border.width: critical ? 2 : 1
    border.color: critical ? Theme.red : Theme.pillBorder

    layer.enabled: elevated
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.8
        shadowColor: Qt.rgba(0, 0, 0, 0.6)
        shadowVerticalOffset: 8
    }

    Behavior on color {
        ColorAnimation {
            duration: 100
        }
    }

    Image {
        id: imageMeasure
        visible: false
        source: root.payload.image || ""
        asynchronous: true
    }

    // Card background click: invokes the default action, or dismisses when the
    // sender did not provide one. Action buttons and the close button sit above
    // this handler and consume their own clicks.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: root.defaultActivated()
    }

    Column {
        id: mainColumn
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: root.padding
        }
        spacing: Math.round(8 * root.uiScale)

        Rectangle {
            id: banner
            width: parent.width
            height: Math.round(150 * root.uiScale)
            radius: Math.round(12 * root.uiScale)
            visible: root.hasBanner
            clip: true

            layer.enabled: visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: bannerMask
            }

            Image {
                anchors.fill: parent
                source: root.payload.image || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Rectangle {
            id: bannerMask
            anchors.fill: banner
            radius: banner.radius
            visible: false
            layer.enabled: true
        }

        RowLayout {
            width: parent.width - root.closeReserve
            spacing: Math.round(8 * root.uiScale)

            Item {
                id: avatarSlot
                visible: root.avatarImage
                Layout.preferredWidth: Math.round(40 * root.uiScale)
                Layout.preferredHeight: Math.round(40 * root.uiScale)

                Rectangle {
                    id: avatar
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.alpha(Theme.text, 0.08)
                    clip: true

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: avatarMask
                    }

                    Image {
                        anchors.fill: parent
                        source: root.payload.image || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Rectangle {
                    id: avatarMask
                    anchors.fill: parent
                    radius: avatar.radius
                    visible: false
                    layer.enabled: true
                }
            }

            IconImage {
                visible: !root.avatarImage && root.appIconSource.length > 0
                Layout.preferredWidth: Math.round(16 * root.uiScale)
                Layout.preferredHeight: Math.round(16 * root.uiScale)
                source: root.appIconSource
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.payload.appName || "Notification"
                color: Theme.alpha(Theme.text, 0.7)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                visible: root.showTimestamp
                Layout.alignment: Qt.AlignVCenter
                text: NotificationLib.formatTimestamp(root.payload.timestamp, root.now)
                color: Theme.alpha(Theme.text, 0.45)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontXs
            }
        }

        Text {
            width: parent.width
            text: root.payload.summary || ""
            color: Theme.text
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontLg
            font.weight: Font.DemiBold
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            visible: text.length > 0
        }

        Text {
            width: parent.width
            text: root.payload.body || ""
            color: Theme.alpha(Theme.text, 0.8)
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontSm
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            maximumLineCount: root.maxBodyLines
            elide: Text.ElideRight
            visible: text.length > 0
        }

        Flow {
            width: parent.width
            spacing: Math.round(6 * root.uiScale)

            Repeater {
                model: root.visibleActions

                delegate: Rectangle {
                    id: actionButton
                    required property var modelData
                    required property int index

                    width: actionLabel.implicitWidth + Math.round(20 * root.uiScale)
                    height: Math.round(26 * root.uiScale)
                    radius: height / 2
                    color: actionHover.hovered ? Theme.alpha(Theme.text, 0.16) : Theme.alpha(Theme.text, 0.08)

                    Behavior on color {
                        ColorAnimation {
                            duration: 100
                        }
                    }

                    Text {
                        id: actionLabel
                        anchors.centerIn: parent
                        text: actionButton.modelData.text || actionButton.modelData.identifier
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.Medium
                    }

                    HoverHandler {
                        id: actionHover
                    }

                    TapHandler {
                        onTapped: root.actionActivated(actionButton.modelData.identifier)
                    }
                }
            }
        }
    }

    Rectangle {
        visible: root.showClose
        anchors {
            top: parent.top
            right: parent.right
            margins: Math.round(8 * root.uiScale)
        }
        width: Math.round(24 * root.uiScale)
        height: Math.round(24 * root.uiScale)
        radius: width / 2
        color: closeHover.hovered ? Theme.alpha(Theme.text, 0.2) : "transparent"
        z: 10

        Text {
            anchors.centerIn: parent
            text: "×"
            color: Theme.alpha(Theme.text, 0.6)
            font.pixelSize: Math.round(16 * root.uiScale)
        }

        HoverHandler {
            id: closeHover
        }

        TapHandler {
            onTapped: root.dismissed()
        }
    }

    HoverHandler {
        id: cardHover
        onHoveredChanged: root.hoverChanged(cardHover.hovered)
    }
}
