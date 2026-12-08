import QtQuick
import Quickshell
import "../../services"

Item {
    id: root

    property int spacing: 3
    readonly property var recentDays: GitHubService && GitHubService.days ? GitHubService.days.slice(-120) : []
    
    // Número de colunas (semanas)
    readonly property int numWeeks: Math.max(1, Math.ceil(root.recentDays.length / 7))

    // MÁGICA AQUI: Calcula o tamanho do quadrado para preencher a largura total fornecida
    readonly property int cellSize:
        Math.max(1, Math.floor((width - (numWeeks - 1) * spacing) / numWeeks))

    implicitWidth: numWeeks * cellSize + (numWeeks - 1) * spacing
    implicitHeight: 7 * cellSize + 6 * spacing

    // Variáveis para o Tooltip
    property var hoveredDay: null
    property point hoverPos: Qt.point(0, 0)

    Row {
        id: row
        anchors.fill: parent
        spacing: root.spacing

        Repeater {
            model: root.numWeeks

            Column {
                required property int index
                spacing: root.spacing

                Repeater {
                    model: 7
                    delegate: Rectangle {
                        required property int modelData
                        readonly property var dayData: root.recentDays[index * 7 + modelData]

                        width: root.cellSize
                        height: root.cellSize
                        radius: Math.max(1, Math.round(root.cellSize * 0.2))
                        visible: dayData !== undefined

                        // Cores mapeadas do JSON do GitHub
                        color: {
                            if (!dayData || dayData.count === 0) return Theme.alpha(Theme.text, 0.1)
                            if (dayData.level === 1) return Theme.alpha(Theme.green, 0.4)
                            if (dayData.level === 2) return Theme.alpha(Theme.green, 0.6)
                            if (dayData.level === 3) return Theme.alpha(Theme.green, 0.8)
                            return Theme.green
                        }

                        HoverHandler {
                            id: hover
                            onHoveredChanged: {
                                if (hovered && dayData) {
                                    root.hoveredDay = dayData
                                    // Pega a posição absoluta do mouse na janela
                                    const pos = root.mapToItem(null, point.position.x, point.position.y)
                                    root.hoverPos = pos
                                } else if (!hovered && root.hoveredDay === dayData) {
                                    root.hoveredDay = null
                                }
                            }
                        }

                        border.width: hover.hovered ? 1 : 0
                        border.color: Theme.text

                        TapHandler {
                            onTapped: {
                                if (GitHubService) {
                                    Quickshell.execDetached(["xdg-open", "https://github.com/" + GitHubService.username])
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ===== Tooltip Flutuante (PopupWindow) =====
    PopupWindow {
        id: tooltip
        // Ancora na janela do ControlCenter
        anchor.window: root.QsWindow.window
        // Centraliza o tooltip acima do mouse
        anchor.rect.x: root.hoverPos.x - (implicitWidth / 2)
        anchor.rect.y: root.hoverPos.y - implicitHeight - 8
        
        visible: root.hoveredDay !== null
        implicitWidth: tooltipText.implicitWidth + 16
        implicitHeight: tooltipText.implicitHeight + 8
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder
            radius: 6
            
            Text {
                id: tooltipText
                anchors.centerIn: parent
                text: root.hoveredDay ? (root.hoveredDay.count + " commits em " + root.hoveredDay.date) : ""
                color: Theme.text
                font.family: "Noto Sans"
                font.pixelSize: 10
            }
        }
    }
}