import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Item {
    id: root

    property var themes: []
    property string selectedId: ""
    property bool busy: false

    signal selected(string id)

    readonly property real columns: Math.max(1, Math.floor(width / 220))
    readonly property real cellWidth: width / columns
    readonly property real cellHeight: Math.round(cellWidth * 0.62) + 54

    GridView {
        id: grid

        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: root.cellWidth
        cellHeight: root.cellHeight
        model: root.themes
        visible: root.themes.length > 0

        delegate: ThemeCard {
            required property var modelData
            required property int index

            width: grid.cellWidth - 10
            height: grid.cellHeight - 10
            themeData: modelData
            selected: modelData.id === root.selectedId
            opacity: root.busy ? 0.6 : 1
            onActivated: root.selected(modelData.id)
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 320)
        visible: root.themes.length === 0
        spacing: 6

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Theme.glyphMonitor
            color: Theme.alpha(Theme.text, 0.25)
            font.family: Theme.nerdFont
            font.pixelSize: 30
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: SddmService.scanning ? "Procurando temas..." : "Nenhum tema encontrado"
            color: Theme.alpha(Theme.text, 0.55)
            font.family: Theme.bodyFont
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Text {
            Layout.fillWidth: true
            visible: !SddmService.scanning
            horizontalAlignment: Text.AlignHCenter
            text: "Procure em /usr/share/sddm/themes, ~/.local/share/sddm/themes ou ~/.themes/sddm."
            color: Theme.alpha(Theme.text, 0.35)
            font.family: Theme.bodyFont
            font.pixelSize: 9
            wrapMode: Text.WordWrap
        }
    }
}
