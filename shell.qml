import Quickshell
import Quickshell.Io
import "components"
import "components/bar"

ShellRoot {
    id: root

    IpcHandler {
        target: "overlay"

        function toggle(): void {
            const o = overlayLoader.item
            if (!o) return
            if (!o.visible) o.prepareShow()
            o.visible = !o.visible
        }

        function show(): void {
            const o = overlayLoader.item
            if (!o) return
            o.prepareShow()
            o.visible = true
        }

        function hide(): void {
            if (overlayLoader.item)
                overlayLoader.item.visible = false
        }

        function next(): void {
            if (overlayLoader.item) overlayLoader.item.invokeNext()
        }

        function previous(): void {
            if (overlayLoader.item) overlayLoader.item.invokePrevious()
        }

        function playpause(): void {
            if (overlayLoader.item) overlayLoader.item.invokePlayPause()
        }

        function shuffle(): void {
            if (overlayLoader.item) overlayLoader.item.invokeShuffle()
        }

        function queue(): void {
            if (overlayLoader.item) overlayLoader.item.invokeQueue()
        }

        function status(): string {
            if (!overlayLoader.item)
                return "{\"running\":false}"
            return overlayLoader.item.debugStatus()
        }
    }

    // IPC do powermenu — dispara o mesmo script do Waybar.
    // Útil para binds do Hyprland (ex: SUPER+SHIFT+E → ipc call powermenu open).
    IpcHandler {
        target: "powermenu"

        function open(): void {
            Quickshell.execDetached(["sh", "-c",
                Quickshell.env("HOME") + "/.config/waybar/scripts/powermenu.sh"])
        }
        function toggle(): void { open() }
        function close(): void { /* n/a — o script controla seu próprio ciclo */ }
    }

    LazyLoader {
        id: overlayLoader
        active: true
        component: Overlay { visible: false }
    }

    BarWindow { }
}