import QtQuick
import Quickshell.Widgets
import "../../services"

Item {
    id: root

    property string filePath: ""
    // Slots outside the immediate neighbourhood keep their card but do not
    // decode an image, so the picker never holds more than three previews.
    property bool previewEnabled: true
    property real cornerRadius: 4
    property int shadowOffset: 8
    property real cardOpacity: 1.0
    property int thumbWidth: 480
    property int thumbHeight: 270
    property real skewAmount: 0.15

    signal clicked()

    readonly property string imageSource: root.filePath.length > 0 && root.previewEnabled
                                           ? "file://" + root.filePath
                                           : ""

    property string _lastGood: ""

    opacity: cardOpacity

    onImageSourceChanged: {
        if (imageSource.length === 0)
            _lastGood = ""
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
                source: root.previewEnabled && root._lastGood.length > 0
                        ? "file://" + root._lastGood
                        : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: root.thumbWidth
                sourceSize.height: root.thumbHeight
            }

            Image {
                id: topImage
                anchors.fill: parent
                source: root.imageSource
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: root.thumbWidth
                sourceSize.height: root.thumbHeight
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
                }

                onStatusChanged: {
                    if (String(source) !== root.imageSource)
                        return
                    if (status === Image.Ready)
                        root._lastGood = root.filePath
                    else if (status === Image.Error)
                        root._lastGood = ""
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
