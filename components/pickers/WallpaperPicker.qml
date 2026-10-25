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

    readonly property real centerWidth: Math.min(width * 0.5, height * 0.6 * 16/9)
    readonly property real centerHeight: centerWidth * 9 / 16
    readonly property real sideWidth: centerWidth * 0.65
    readonly property real sideHeight: centerHeight * 0.65
    readonly property real sideOffset: centerWidth * 0.55

    readonly property string currentFile: Wallpapers.at(Wallpapers.currentIndex)
    readonly property string prevFile: Wallpapers.at(Wallpapers.currentIndex - 1)
    readonly property string nextFile: Wallpapers.at(Wallpapers.currentIndex + 1)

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

        Keys.onEscapePressed: (event) => {
            root.closeRequested(); event.accepted = true
        }
        Keys.onLeftPressed: (event) => {
            Wallpapers.prev(); event.accepted = true
        }
        Keys.onRightPressed: (event) => {
            Wallpapers.next(); event.accepted = true
        }
        Keys.onReturnPressed: (event) => {
            root.applyCurrent(); event.accepted = true
        }
        Keys.onEnterPressed: (event) => {
            root.applyCurrent(); event.accepted = true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        
        
        
        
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

        
        WallpaperCard {
            id: leftCard
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -root.sideOffset
            width: root.sideWidth
            height: root.sideHeight
            filePath: root.prevFile
            cornerRadius: 16
            shadowBlur: 0.9
            shadowOffset: 14
            cardOpacity: root.prevFile.length > 0 ? 0.72 : 0
            thumbWidth: 480
            thumbHeight: 270
            z: 0
            onClicked: Wallpapers.prev()
        }

        
        WallpaperCard {
            id: rightCard
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.sideOffset
            width: root.sideWidth
            height: root.sideHeight
            filePath: root.nextFile
            cornerRadius: 16
            shadowBlur: 0.9
            shadowOffset: 14
            cardOpacity: root.nextFile.length > 0 ? 0.72 : 0
            thumbWidth: 480
            thumbHeight: 270
            z: 0
            onClicked: Wallpapers.next()
        }

        
        WallpaperCard {
            id: centerCard
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            width: root.centerWidth
            height: root.centerHeight
            filePath: root.currentFile
            cornerRadius: 22
            shadowBlur: 1.0
            shadowOffset: 24
            thumbWidth: 960
            thumbHeight: 540
            z: 1
            onClicked: root.applyCurrent()

            Text {
                anchors.centerIn: parent
                visible: root.currentFile.length === 0
                text: Wallpapers.loading
                      ? "Carregando..."
                      : "No wallpaper found"
                color: Theme.alpha(Theme.text, 0.5)
                font.family: "Noto Sans"
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                width: parent.width - 40
                wrapMode: Text.WordWrap
            }
        }

        
        Column {
            anchors {
                top: centerCard.bottom
                topMargin: 28
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 8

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
                spacing: 20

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
                    text: "Preparing cache: "
                          + Wallpapers.thumbsDone + "/" + Wallpapers.thumbsTotal
                    color: Qt.rgba(1, 1, 1, 0.55)
                    style: Text.Outline
                    styleColor: "#000000"
                    font.family: "Noto Sans"
                    font.pixelSize: 11
                }

                Text {
                    visible: !Wallpapers.thumbsGenerating
                    text: "← →  ·  Enter to apply  ·  Esc to close"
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