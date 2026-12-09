import "."
import "../../lib/carousel.js" as CarouselLib
import "../../services"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    property bool opened: false
    // Five visible cards plus one preload buffer on each side. The buffers sit
    // at ±3, where opacity is zero, so an entering card is already decoded
    // before it becomes visible.
    readonly property int maxSlots: 7
    // Seven slots give one invisible preload buffer per side. Five items are
    // kept on a five-slot rail so the buffers cannot duplicate a visible card.
    readonly property int slotCount: Wallpapers.count === 5 ? 5 : (Wallpapers.count >= 6 ? maxSlots : Math.max(1, Wallpapers.count))
    readonly property int centerSlot: Math.floor(slotCount / 2)
    readonly property bool canSlide: Wallpapers.count >= 5
    readonly property real cardHeight: height * 0.25
    readonly property real cardWidth: cardHeight * 16 / 9
    readonly property real cardSpacing: width * 0.01
    readonly property real slotStep: cardWidth + cardSpacing
    readonly property real centerX: width / 2
    readonly property real centerY: height / 2
    readonly property int displayIndex: {
        const n = Wallpapers.count;
        if (n === 0)
            return 0;

        const i = Math.round(carouselPosition);
        return ((i % n) + n) % n;
    }
    readonly property string currentFile: Wallpapers.at(displayIndex)
    // A rolling window of absolute item indices. Moving one step recycles the
    // slot that left the window to the opposite side; the other four keep their
    // identity and only move.
    property var carouselItems: []
    property real carouselPosition: 0
    property real carouselTarget: 0
    property bool carouselSliding: false
    property int queuedDirection: 0

    signal closeRequested()

    function itemForSlot(slot) {
        if (slot < 0 || slot >= carouselItems.length)
            return Wallpapers.currentIndex;

        return carouselItems[slot];
    }

    function relativeForSlot(slot) {
        return CarouselLib.relative(itemForSlot(slot), carouselPosition);
    }

    function opacityFor(position) {
        const distance = Math.abs(position);
        if (distance >= 3)
            return 0;

        if (distance <= 1)
            return 1 - 0.3 * distance;

        return 0.7 - 0.35 * (distance - 1);
    }

    function scaleFor(position) {
        const distance = Math.abs(position);
        if (distance <= 1)
            return 1 - 0.06 * distance;

        return 0.94 - 0.06 * Math.min(distance - 1, 1);
    }

    function rebuildWindow() {
        if (Wallpapers.count === 0) {
            carouselItems = [];
            return ;
        }
        carouselItems = CarouselLib.initialWindow(Math.round(carouselTarget), slotCount, centerSlot);
    }

    function resetCarousel() {
        slideAnimation.stop();
        carouselSliding = false;
        queuedDirection = 0;
        carouselPosition = Wallpapers.currentIndex;
        carouselTarget = carouselPosition;
        rebuildWindow();
    }

    function syncFromService() {
        if (carouselSliding)
            return ;

        if (carouselItems.length !== slotCount || Math.round(carouselPosition) !== Wallpapers.currentIndex)
            resetCarousel();

    }

    function step(direction) {
        if (Wallpapers.count <= 1)
            return ;

        if (!canSlide) {
            if (direction > 0)
                Wallpapers.next();
            else
                Wallpapers.prev();
            resetCarousel();
            return ;
        }
        if (carouselSliding) {
            queuedDirection = direction;
            return ;
        }
        startStep(direction);
    }

    function startStep(direction) {
        carouselSliding = true;
        carouselTarget = carouselPosition + direction;
        carouselItems = CarouselLib.normalizeWindow(carouselItems, carouselTarget, centerSlot, Wallpapers.count);
        slideAnimation.stop();
        slideAnimation.from = carouselPosition;
        slideAnimation.to = carouselTarget;
        slideAnimation.restart();
    }

    function finishStep() {
        carouselPosition = carouselTarget;
        carouselSliding = false;
        Wallpapers.select(Math.round(carouselPosition));
        if (queuedDirection !== 0) {
            const direction = queuedDirection;
            queuedDirection = 0;
            Qt.callLater(() => {
                return root.startStep(direction);
            });
        }
    }

    function applyCurrent() {
        const path = root.currentFile;
        if (!path || path.length === 0)
            return ;

        Wallpapers.requestApply(path);
        root.closeRequested();
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-wallpaper-picker"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: opened
    Component.onCompleted: resetCarousel()
    onOpenedChanged: {
        if (opened) {
            Wallpapers.prepare();
            resetCarousel();
            contentRoot.forceActiveFocus();
        } else {
            slideAnimation.stop();
            carouselSliding = false;
            queuedDirection = 0;
        }
    }

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    Connections {
        function onCurrentIndexChanged() {
            root.syncFromService();
        }

        function onCountChanged() {
            root.resetCarousel();
        }

        target: Wallpapers
    }

    Item {
        id: contentRoot

        anchors.fill: parent
        focus: root.opened
        Keys.onEscapePressed: (event) => {
            root.closeRequested();
            event.accepted = true;
        }
        Keys.onLeftPressed: (event) => {
            root.step(-1);
            event.accepted = true;
        }
        Keys.onRightPressed: (event) => {
            root.step(1);
            event.accepted = true;
        }
        Keys.onReturnPressed: (event) => {
            root.applyCurrent();
            event.accepted = true;
        }
        Keys.onEnterPressed: (event) => {
            root.applyCurrent();
            event.accepted = true;
        }

        // Fundo clicável = fechar
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Repeater {
            model: root.slotCount

            WallpaperCard {
                required property int index
                readonly property real position: root.relativeForSlot(index)

                x: root.centerX + position * root.slotStep - root.cardWidth / 2
                y: root.centerY - root.cardHeight / 2
                width: root.cardWidth
                height: root.cardHeight
                filePath: root.opened ? Wallpapers.at(root.itemForSlot(index)) : ""
                visible: root.opened && Wallpapers.count > 0
                enabled: !root.carouselSliding && Math.abs(position) <= 2
                // Stack by proximity to the centre instead of delegate order,
                // so both directions overlap the same way.
                z: -Math.abs(position)
                cardOpacity: root.opacityFor(position)
                scale: root.scaleFor(position)
                skewAmount: 0.15
                cornerRadius: 4
                shadowOffset: 8
                onClicked: {
                    if (Math.abs(position) < 0.5)
                        root.applyCurrent();
                    else
                        root.step(position < 0 ? -1 : 1);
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
            spacing: 10

            anchors {
                top: parent.top
                topMargin: root.centerY + root.cardHeight * 0.5 + 40
                horizontalCenter: parent.horizontalCenter
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    if (root.currentFile.length === 0)
                        return "";

                    const parts = root.currentFile.split("/");
                    return parts[parts.length - 1];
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
                    text: Wallpapers.count > 0 ? (root.displayIndex + 1) + " / " + Wallpapers.count : "—"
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
        property: "carouselPosition"
        duration: 320
        easing.type: Easing.OutCubic
        onFinished: root.finishStep()
    }

}
