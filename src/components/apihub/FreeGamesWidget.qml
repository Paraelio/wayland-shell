import QtQuick
import QtQuick.Layouts
import Quickshell
import QtQuick.Effects
import "../../services"

ListView {
    id: root

    clip: true
    spacing: 10
    model: FreeGames.games
    boundsBehavior: Flickable.StopAtBounds

    property int selectedIndex: 0

    function moveSelection(delta) {
        if (model.length === 0) return
        selectedIndex = Math.max(0, Math.min(model.length - 1, selectedIndex + delta))
        positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function activate() {
        if (selectedIndex >= 0 && selectedIndex < model.length) {
            Quickshell.execDetached(["xdg-open", model[selectedIndex].url])
        }
    }

    delegate: Rectangle {
        required property var modelData
        required property int index

        readonly property bool isSelected: index === root.selectedIndex

        width: ListView.view.width
        height: 110
        radius: 12
        color: isSelected ? Theme.alpha(Theme.blue, 0.15) : Theme.alpha(Theme.text, 0.04)
        border.width: isSelected ? 2 : 1
        border.color: isSelected ? Theme.blue : Theme.alpha(Theme.text, 0.08)

        Behavior on color { ColorAnimation { duration: 100 } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 16

            Image {
                Layout.preferredWidth: 150
                Layout.preferredHeight: 90
                source: modelData.thumbnail || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                clip: true
                
                layer.enabled: true
                layer.effect: MultiEffect { 
                    maskEnabled: true
                    maskSource: imgMask 
                }
            }
            Rectangle {
                id: imgMask
                Layout.preferredWidth: 150
                Layout.preferredHeight: 90
                radius: 8
                visible: false
                layer.enabled: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: modelData.title || ""
                    color: Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: modelData.platform || ""
                    color: Theme.alpha(Theme.text, 0.6)
                    font.family: "Noto Sans"
                    font.pixelSize: 12
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        visible: modelData.worth !== "N/A"
                        Layout.preferredWidth: worthText.implicitWidth + 12
                        Layout.preferredHeight: 20
                        radius: 4
                        color: Theme.alpha(Theme.green, 0.2)
                        
                        Text {
                            id: worthText
                            anchors.centerIn: parent
                            text: modelData.worth
                            color: Theme.green
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                        }
                    }

                    Text {
                        text: "Ends in: " + modelData.endDate
                        color: Theme.alpha(Theme.text, 0.5)
                        font.family: "Noto Sans"
                        font.pixelSize: 11
                    }
                }
            }
            
            Text {
                text: "󰁔"
                color: isSelected ? Theme.blue : "transparent"
                font.family: Theme.nerdFont
                font.pixelSize: 20
            }
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: if (hovered) root.selectedIndex = index
        }

        TapHandler {
            onTapped: {
                root.selectedIndex = index
                root.activate()
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: FreeGames.games.length === 0
        text: FreeGames.loading ? "Fetching free games..." : "No free games found at the moment."
        color: Theme.alpha(Theme.text, 0.5)
        font.family: "Noto Sans"
        font.pixelSize: 14
    }
}