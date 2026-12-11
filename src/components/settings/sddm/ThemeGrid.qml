import QtQuick
import QtQuick.Layouts
import "../../../lib/sddm.js" as SddmLib
import "../../../services"
import "."

Item {
    id: root

    property var themes: []
    property string selectedId: ""
    property bool busy: false

    signal selected(string id)

    readonly property real columns: Math.max(1, Math.floor(width / 270))
    readonly property real cellWidth: width / columns
    readonly property real cellHeight: Math.round(cellWidth * 0.62) + 96

    function indexOfSelected(): int {
        for (let i = 0; i < root.themes.length; i++) {
            if (root.themes[i].id === root.selectedId)
                return i;
        }
        return root.themes.length > 0 ? 0 : -1;
    }

    function revealIndex(index) {
        if (index < 0 || index >= root.themes.length)
            return;

        grid.currentIndex = index;
        grid.positionViewAtIndex(index, GridView.Contain);
    }

    function revealSelected() {
        const index = root.indexOfSelected();
        if (index < 0)
            return;

        root.revealIndex(index);
    }

    // Arrow keys move the current cell in visual grid order. Left and right
    // stay within a row; up and down move by one row and stop at the edges.
    function moveSelection(dx, dy) {
        const count = root.themes.length;
        if (count === 0)
            return;

        let index = root.indexOfSelected();
        if (index < 0)
            index = 0;

        const next = SddmLib.gridNeighbor(index, dx, dy, root.columns, count);
        if (next < 0)
            return;

        root.revealIndex(next);
        root.selected(root.themes[next].id);
    }

    onSelectedIdChanged: Qt.callLater(root.revealSelected)
    onThemesChanged: Qt.callLater(root.revealSelected)
    Component.onCompleted: root.revealSelected()

    GridView {
        id: grid

        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: root.cellWidth
        cellHeight: root.cellHeight
        model: root.themes
        visible: root.themes.length > 0
        onCurrentIndexChanged: {
            if (currentIndex < 0 || currentIndex >= root.themes.length)
                return;
            const id = root.themes[currentIndex].id;
            if (id !== root.selectedId)
                root.selected(id);
        }

        delegate: ThemeCard {
            required property var modelData
            required property int index

            width: grid.cellWidth - 14
            height: grid.cellHeight - 14
            themeData: modelData
            selected: modelData.id === root.selectedId
            opacity: root.busy ? 0.6 : 1
            onActivated: root.selected(modelData.id)
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 460)
        visible: root.themes.length === 0
        spacing: 10

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Theme.glyphMonitor
            color: Theme.alpha(Theme.text, 0.25)
            font.family: Theme.nerdFont
            font.pixelSize: Math.round(Theme.fontXl * 1.6)
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: SddmService.scanning ? "Procurando temas..." : "Nenhum tema encontrado"
            color: Theme.alpha(Theme.text, 0.55)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontLg
            wrapMode: Text.WordWrap
        }

        Text {
            Layout.fillWidth: true
            visible: !SddmService.scanning
            horizontalAlignment: Text.AlignHCenter
            text: "Procure em /usr/share/sddm/themes, ~/.local/share/sddm/themes ou ~/.themes/sddm."
            color: Theme.alpha(Theme.text, 0.35)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontSm
            wrapMode: Text.WordWrap
        }
    }
}
