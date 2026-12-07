import QtQuick
import Quickshell.Widgets
import "../../services"

Item {
    id: root

    property string filePath: ""
    property real cornerRadius: 4
    property int shadowOffset: 8
    property real cardOpacity: 1.0
    property int thumbWidth: 480
    property int thumbHeight: 270
    property real skewAmount: 0.15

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
        transformOrigin: Item.TopLeft
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(
                1, root.skewAmount, 0, 0,
                0, 1, 0, 0,
                0, 0, 1, 0,
                0, 0, 0, 1
            )
        }

        Rectangle {
            x: 0
            y: root.shadowOffset
            width: parent.width
            height: parent.height
            radius: root.cornerRadius
            color: Qt.rgba(0, 0, 0, 0.55)
        }
    }
    Item {
        anchors.fill: parent
        transformOrigin: Item.TopLeft
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(
                1, root.skewAmount, 0, 0,
                0, 1, 0, 0,
                0, 0, 1, 0,
                0, 0, 0, 1
            )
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
        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 1
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}