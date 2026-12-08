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

    readonly property int maxCards: 5
    readonly property int cardCount: Math.min(maxCards, Math.max(1, Wallpapers.count))
    readonly property int centerSlot: Math.floor(cardCount / 2)
    readonly property bool canSlide: Wallpapers.count >= maxCards

    readonly property real cardHeight: height * 0.25
    readonly property real cardWidth: cardHeight * 16 / 9
    readonly property real cardSpacing: width * 0.01
    readonly property real slotStep: cardWidth + cardSpacing
    readonly property real centerX: width / 2
    readonly property real centerY: height / 2

    readonly property string currentFile: Wallpapers.at(Wallpapers.currentIndex)

    // Fractional offset used to animate the rail while the five card objects
    // themselves stay in place. Content is updated when the animation ends.
    property real slideOffset: 0
    property int slideDirection: 0
    property int queuedDirection: 0
    property bool sliding: false

    function effectivePosition(slot) {
        return (slot - centerSlot) + slideOffset / slotStep
    }

    function opacityFor(position) {
        const distance = Math.abs(position)
        if (distance >= 3) return 0
        if (distance <= 1) return 1 - 0.3 * distance
        return 0.7 - 0.35 * (distance - 1)
    }

    function scaleFor(position) {
        const distance = Math.abs(position)
        if (distance <= 1) return 1 - 0.06 * distance
        return 0.94 - 0.06 * Math.min(distance - 1, 1)
    }

    function navigate(direction) {
        if (Wallpapers.count <= 1)
            return
        if (!canSlide) {
            if (direction > 0) Wallpapers.next()
            else Wallpapers.prev()
            return
        }
        if (sliding) {
            queuedDirection = direction
            return
        }
        slideDirection = direction
        sliding = true
        slideAnimation.from = 0
        slideAnimation.to = -direction * slotStep
        slideAnimation.restart()
    }

    function commitSlide() {
        const direction = slideDirection
        slideOffset = 0
        sliding = false
        slideDirection = 0
        if (direction > 0) Wallpapers.next()
        else Wallpapers.prev()

        if (queuedDirection !== 0) {
            const nextDirection = queuedDirection
            queuedDirection = 0
            Qt.callLater(() => root.navigate(nextDirection))
        }
    }

    onOpenedChanged: {
        if (opened) {
            Wallpapers.prepare()
            contentRoot.forceActiveFocus()
        } else {
            slideAnimation.stop()
            sliding = false
            slideOffset = 0
            slideDirection = 0
            queuedDirection = 0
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
        Keys.onLeftPressed:   (event) => { root.navigate(-1); event.accepted = true }
        Keys.onRightPressed:  (event) => { root.navigate(1); event.accepted = true }
        Keys.onReturnPressed: (event) => { root.applyCurrent(); event.accepted = true }
        Keys.onEnterPressed:  (event) => { root.applyCurrent(); event.accepted = true }

        // Fundo clicável = fechar
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Repeater {
            model: root.cardCount

            WallpaperCard {
                id: card
                required property int index

                readonly property int slot: index - root.centerSlot
                readonly property real position: root.effectivePosition(index)

                x: root.centerX + position * root.slotStep - root.cardWidth / 2
                y: root.centerY - root.cardHeight / 2

                width:  root.cardWidth
                height: root.cardHeight

                filePath: root.opened
                          ? Wallpapers.at(Wallpapers.currentIndex + slot)
                          : ""
                previewEnabled: Math.abs(position) <= 1.5
                                || (root.sliding && Math.abs(position) <= 2.5)

                visible: root.opened && Wallpapers.count > 0
                         && Math.abs(position) < 3
                enabled: !root.sliding && Math.abs(slot) <= 2

                cardOpacity: root.opacityFor(position)
                scale: root.scaleFor(position)

                skewAmount: 0.15
                cornerRadius: 4
                shadowOffset: 8

                onClicked: {
                    if (slot === 0) root.applyCurrent()
                    else root.navigate(slot < 0 ? -1 : 1)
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
            }
        }
    }

    NumberAnimation {
        id: slideAnimation
        target: root
        property: "slideOffset"
        duration: 320
        easing.type: Easing.OutCubic
        onFinished: root.commitSlide()
    }
}
