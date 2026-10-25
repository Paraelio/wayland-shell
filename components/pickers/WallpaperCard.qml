import QtQuick
import Quickshell.Widgets
import QtQuick.Effects
import "../../services"

Item {
    id: root

    property string filePath: ""
    property int cornerRadius: 16
    property real shadowBlur: 0.9
    property int shadowOffset: 14
    property real cardOpacity: 1.0
    property int thumbWidth: 480
    property int thumbHeight: 270

    signal clicked()

    readonly property string imageSource: {
        if (!filePath) return ""
        const thumb = Wallpapers.thumbFor(filePath)
        return thumb ? "file://" + thumb : "file://" + filePath
    }

    property string _lastGood: ""

    opacity: cardOpacity

    
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: root.shadowBlur
            shadowColor: Qt.rgba(0, 0, 0, 0.75)
            shadowVerticalOffset: root.shadowOffset
        }

        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theme.mantle
        }
    }

    
    ClippingRectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: Theme.mantle

        Image {
            anchors.fill: parent
            source: root._lastGood ? "file://" + root._lastGood : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: root.thumbWidth
            sourceSize.height: root.thumbHeight
        }

        Image {
            id: topImage
            anchors.fill: parent
            source: root.imageSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: root.thumbWidth
            sourceSize.height: root.thumbHeight
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
            }

            onStatusChanged: {
                if (status === Image.Ready && source === root.imageSource) {
                    const p = Wallpapers.thumbFor(root.filePath)
                    root._lastGood = p ? p : root.filePath
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}