import QtQuick
import QtQuick.Layouts
import "../../services"

Item {
    id: root

    property bool expanded: false

    implicitHeight: header.height
        + (expanded ? (Audio.sinks.length * 32 + 6) : 0)
    Behavior on implicitHeight {
        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 4

        Item {
            id: header
            Layout.fillWidth: true
            Layout.preferredHeight: 30

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "\uf028"
                    color: Theme.alpha(Theme.text, 0.7)
                    font.family: Theme.nerdFont
                    font.pixelSize: 13
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: {
                        const n = Audio.defaultSinkName
                        if (!n) return "—"
                        const s = Audio.sinks.find(s => s.name === n)
                        return s ? s.description : n
                    }
                    color: Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 11
                    color: chevronHover.hovered
                           ? Theme.alpha(Theme.text, 0.12)
                           : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "\uf078"
                        color: Theme.alpha(Theme.text, 0.7)
                        font.family: Theme.nerdFont
                        font.pixelSize: 9
                        rotation: root.expanded ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: 120 } }
                    }

                    HoverHandler { id: chevronHover }
                    TapHandler { onTapped: root.expanded = !root.expanded }
                }
            }
        }

        Repeater {
            model: root.expanded ? Audio.sinks : []

            Rectangle {
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: 28
                radius: 6
                color: modelData.name === Audio.defaultSinkName
                       ? Theme.alpha(Theme.blue, 0.18)
                       : (sinkHover.hovered
                          ? Theme.alpha(Theme.text, 0.08)
                          : "transparent")

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: modelData.name === Audio.defaultSinkName
                              ? "\uf00c"
                              : "\uf111"
                        color: modelData.name === Audio.defaultSinkName
                               ? Theme.blue
                               : Theme.alpha(Theme.text, 0.3)
                        font.family: Theme.nerdFont
                        font.pixelSize: 9
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: modelData.description
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: Theme.fontXs
                        elide: Text.ElideRight
                    }
                }

                HoverHandler { id: sinkHover }
                TapHandler {
                    onTapped: {
                        Audio.setDefaultSink(modelData.name)
                        root.expanded = false
                    }
                }
            }
        }
    }
}