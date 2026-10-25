import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

Item {
    id: root

    property string source: ""
    property url fallback: ""
    property real radius: 24
    property bool circular: false
    property color borderColor: Qt.rgba(1, 1, 1, 0.16)
    property bool shadow: true

    readonly property bool hasArtwork: source.length > 0
    readonly property real effectiveRadius: circular ? Math.min(width, height) / 2 : radius
    property bool artFailed: false

    onSourceChanged: artFailed = false

    // Sombra suave projetada atrás da capa.
    Rectangle {
        id: shadowShape
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "#000000"
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: shadowShape
        source: shadowShape
        visible: root.shadow
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.55
        shadowBlur: 0.8
        shadowVerticalOffset: 14
    }

    ClippingRectangle {
        id: clip
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "transparent"

        Image {
            id: artwork
            anchors.fill: parent
            source: (root.hasArtwork && !root.artFailed) ? root.source : root.fallback
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: 900
            sourceSize.height: 900

            onStatusChanged: {
                if (status === Image.Error && root.hasArtwork && !root.artFailed)
                    root.artFailed = true
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "transparent"
        border.width: 1
        border.color: root.borderColor
    }
}
