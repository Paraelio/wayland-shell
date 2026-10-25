import Quickshell
import Quickshell.Io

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
}
