import Quickshell
import Quickshell.Io
import Quickshell
import Quickshell.Io
import Quickshell.Wayland          // ← novo (para WlrLayershell e WlrLayer)
import Quickshell.Services.Mpris   // ← novo (para Mpris.players)
import "components"                // ← novo (para BarMusicWidget)
ShellRoot {
    id: root

    // O LazyLoader mantém a janela criada (mas invisível) para que o
    // primeiro toggle seja instantâneo.
    IpcHandler {
        target: "overlay"

        function toggle(): void {
            const o = overlayLoader.item
            if (!o)
                return

            if (!o.visible)
                o.prepareShow()

            o.visible = !o.visible
        }

        function show(): void {
            const o = overlayLoader.item
            if (!o)
                return

            o.prepareShow()
            o.visible = true
        }

        function hide(): void {
            if (overlayLoader.item)
                overlayLoader.item.visible = false
        }

        function next(): void {
            if (overlayLoader.item)
                overlayLoader.item.invokeNext()
        }

        function previous(): void {
            if (overlayLoader.item)
                overlayLoader.item.invokePrevious()
        }

        function playpause(): void {
            if (overlayLoader.item)
                overlayLoader.item.invokePlayPause()
        }

        function shuffle(): void {
            if (overlayLoader.item)
                overlayLoader.item.invokeShuffle()
        }

        function queue(): void {
            if (overlayLoader.item)
                overlayLoader.item.invokeQueue()
        }

        function status(): string {
            if (!overlayLoader.item)
                return "{\"running\":false}"

            return overlayLoader.item.debugStatus()
        }
    }

    LazyLoader {
        id: overlayLoader
        active: true

        component: Overlay {
            visible: false
        }
    }
    PanelWindow {
    id: testBar

    anchors { top: true; left: true; right: true }
    implicitHeight: 72
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top

    BarMusicWidget {
        anchors {
            top: parent.top
            topMargin: 12
            horizontalCenter: parent.horizontalCenter
        }
        player: Mpris.players.values[0] ?? null
    }
}
}
