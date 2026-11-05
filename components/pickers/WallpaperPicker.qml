import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick.Effects
import "../../services"
import "."

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-wallpaper-picker"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.Exclusive
                                : WlrKeyboardFocus.None

    visible: opened

    readonly property real cardHeight: height * 0.25
    readonly property real cardWidth: cardHeight * 16 / 9
    readonly property real cardSpacing: width * 0.01
    readonly property real slotStep: cardWidth + cardSpacing
    readonly property real centerX: width / 2
    readonly property real centerY: height / 2

    readonly property string currentFile: Wallpapers.at(Wallpapers.currentIndex)

    onOpenedChanged: {
        if (opened) {
            Wallpapers.prepare()
            contentRoot.forceActiveFocus()
        }
    }

    function applyCurrent() {
        Wallpapers.applyCurrent()
        root.closeRequested()
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened

        Keys.onEscapePressed: (event) => { root.closeRequested(); event.accepted = true }
        Keys.onLeftPressed:   (event) => { Wallpapers.prev(); event.accepted = true }
        Keys.onRightPressed:  (event) => { Wallpapers.next(); event.accepted = true }
        Keys.onReturnPressed: (event) => { root.applyCurrent(); event.accepted = true }
        Keys.onEnterPressed:  (event) => { root.applyCurrent(); event.accepted = true }

        // Fundo clicável = fechar
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        // ---- PRELOAD (mantido) ----
        Repeater {
            model: {
                const arr = []
                for (let i = -15; i <= 15; i++) {
                    if (i === 0) continue
                    arr.push(i)
                }
                return arr
            }

            Image {
                required property int modelData
                visible: false
                asynchronous: true
                cache: true
                source: {
                    const f = Wallpapers.at(Wallpapers.currentIndex + modelData)
                    if (!f) return ""
                    const t = Wallpapers.thumbFor(f)
                    return "file://" + (t || f)
                }
                sourceSize.width: 480
                sourceSize.height: 270
            }
        }
        Repeater {
            model: Wallpapers.count

            WallpaperCard {
                required property int index

                readonly property int  relPos: index - Wallpapers.currentIndex
                readonly property int  absPos: Math.abs(relPos)

                // Posição no "trilho": card central no centro da tela
                x: root.centerX + relPos * root.slotStep - root.cardWidth / 2
                y: root.centerY - root.cardHeight / 2

                width:  root.cardWidth
                height: root.cardHeight

                filePath: Wallpapers.at(index)

                visible: absPos <= 4
                enabled: absPos <= 2

                cardOpacity: {
                    if (absPos === 0) return 1.0
                    if (absPos === 1) return 0.70
                    if (absPos === 2) return 0.35
                    return 0.0
                }
                scale: absPos === 0 ? 1.0 : (absPos === 1 ? 0.94 : 0.88)

                skewAmount: 0.15
                cornerRadius: 4
                shadowOffset: 8

                // Animações de transição
                Behavior on x        { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                Behavior on scale    { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                Behavior on cardOpacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

                onClicked: {
                    if (index === Wallpapers.currentIndex) root.applyCurrent()
                    else if (index < Wallpapers.currentIndex) Wallpapers.prev()
                    else Wallpapers.next()
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: Wallpapers.count === 0
            text: Wallpapers.loading ? "Carregando..." : "Nenhum wallpaper encontrado"
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: "Noto Sans"
            font.pixelSize: 16
        }
        Column {
            anchors {
                top: parent.top
                topMargin: root.centerY + root.cardHeight * 0.5 + 40
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    if (root.currentFile.length === 0) return ""
                    const parts = root.currentFile.split("/")
                    return parts[parts.length - 1]
                }
                color: "#ffffff"
                style: Text.Outline
                styleColor: "#000000"
                font.family: "Noto Sans"
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22

                Text {
                    text: Wallpapers.count > 0
                          ? (Wallpapers.currentIndex + 1) + " / " + Wallpapers.count
                          : "—"
                    color: Qt.rgba(1, 1, 1, 0.75)
                    style: Text.Outline
                    styleColor: "#000000"
                    font.family: "Noto Sans"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Text {
                    visible: Wallpapers.thumbsGenerating
                    text: "Preparando cache: "
                          + Wallpapers.thumbsDone + "/" + Wallpapers.thumbsTotal
                    color: Qt.rgba(1, 1, 1, 0.55)
                    style: Text.Outline
                    styleColor: "#000000"
                    font.family: "Noto Sans"
                    font.pixelSize: 11
                }

                
            }
        }
    }
}