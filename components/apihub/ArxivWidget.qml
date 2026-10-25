import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"

ListView {
    id: root

    clip: true
    spacing: 10
    model: ArxivService.articles
    boundsBehavior: Flickable.StopAtBounds

    property int selectedIndex: 0

    function moveSelection(delta) {
        if (model.length === 0) return
        selectedIndex = Math.max(0, Math.min(model.length - 1, selectedIndex + delta))
        positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function activate() {
        if (selectedIndex >= 0 && selectedIndex < model.length) {
            Quickshell.execDetached(["xdg-open", model[selectedIndex].link])
        }
    }

    delegate: Rectangle {
        required property var modelData
        required property int index

        readonly property bool isSelected: index === root.selectedIndex

        width: ListView.view.width
        height: 120
        radius: 12
        color: isSelected ? Theme.alpha(Theme.blue, 0.15) : Theme.alpha(Theme.text, 0.04)
        border.width: isSelected ? 2 : 1
        border.color: isSelected ? Theme.blue : Theme.alpha(Theme.text, 0.08)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: modelData.title
                color: Theme.text
                font.family: "Noto Sans"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: "By " + modelData.authors.join(", ")
                color: Theme.alpha(Theme.text, 0.6)
                font.family: "Noto Sans"
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: modelData.summary
                color: Theme.alpha(Theme.text, 0.8)
                font.family: "Noto Sans"
                font.pixelSize: 12
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: modelData.published
                    color: Theme.alpha(Theme.text, 0.4)
                    font.pixelSize: 10
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "Read Article 󰁔"
                    color: isSelected ? Theme.blue : Theme.alpha(Theme.text, 0.4)
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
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
        visible: ArxivService.articles.length === 0
        text: ArxivService.loading ? "Fetching articles..." : "No articles found."
        color: Theme.alpha(Theme.text, 0.5)
        font.family: "Noto Sans"
        font.pixelSize: 14
    }
}