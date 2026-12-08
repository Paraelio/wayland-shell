
import Quickshell
import Quickshell.Io
import QtQml
import "src/services"

import "src/components/bar"
import "src/components/background"
import "src/components/notifications"
import "src/components/cc"
import "src/components/apihub"
import "src/components/overlay"
import "src/components/launcher"
import "src/components/menus"
import "src/components/osd"
import "src/components/pickers"
import "src/components/printsc"

import "src/lib/surfaces.js" as Surfaces

ShellRoot {
    id: root

    // One exclusive, keyboard-focus surface at a time. Each transition
    // replaces the whole object so QML bindings re-evaluate.
    property var surfaces: Surfaces.create()
    readonly property bool powerMenuVisible: Surfaces.isOpen(surfaces, "powermenu")
    readonly property bool notificationCenterOpen: Surfaces.isOpen(surfaces, "notifications")
    readonly property bool controlCenterOpen: Surfaces.isOpen(surfaces, "controlcenter")
    readonly property bool launcherOpen: Surfaces.isOpen(surfaces, "launcher")
    readonly property bool clipboardPickerOpen: Surfaces.isOpen(surfaces, "clipboard")
    readonly property bool bluetoothPickerOpen: Surfaces.isOpen(surfaces, "btpicker")
    readonly property bool wifiPickerOpen: Surfaces.isOpen(surfaces, "wifipicker")
    readonly property bool wallpaperPickerOpen: Surfaces.isOpen(surfaces, "wallpaper")
    readonly property bool contextMenuOpen: Surfaces.isOpen(surfaces, "contextmenu")
    readonly property bool apiHubOpen: Surfaces.isOpen(surfaces, "apihub")
    readonly property bool apiHubEnabled: Config.modules.apiHub

    function openSurface(name): void {
        hideOverlay()
        surfaces = Surfaces.open(surfaces, name)
    }

    function closeSurface(name): void {
        surfaces = Surfaces.close(surfaces, name)
    }

    function toggleSurface(name): void {
        if (Surfaces.isOpen(surfaces, name))
            closeSurface(name)
        else
            openSurface(name)
    }

    function hideOverlay(): void {
        if (overlayLoader.item)
            overlayLoader.item.visible = false
        overlayPendingShow = false
    }

    // Controle do overlay sob demanda
    property bool overlayPendingShow: false

    function showOverlay(): void {
        surfaces = Surfaces.closeAll(surfaces)
        overlayPendingShow = true
        overlayLoader.active = true

        const o = overlayLoader.item
        if (o) {
            o.prepareShow()
            o.visible = true
            overlayPendingShow = false
        }
    }

    function toggleOverlay(): void {
        const o = overlayLoader.item

        if (!o) {
            showOverlay()
            return
        }

        if (o.visible) {
            o.visible = false
        } else {
            o.prepareShow()
            o.visible = true
        }
    }

    Connections {
        target: overlayLoader

        function onItemChanged() {
            const o = overlayLoader.item

            if (!o || !root.overlayPendingShow)
                return

            o.prepareShow()
            o.visible = true
            root.overlayPendingShow = false
        }
    }

    IpcHandler {
        target: "overlay"

        function toggle(): void {
            root.toggleOverlay()
        }

        function show(): void {
            root.showOverlay()
        }

        function hide(): void {
            root.hideOverlay()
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

    IpcHandler {
        target: "capture"

        // Native region selection, no grim/slurp.
        function screenshot(): void {
            root.surfaces = Surfaces.closeAll(root.surfaces)
            root.hideOverlay()
            CaptureService.beginSelection("screenshot")
        }

        function record(): void {
            root.surfaces = Surfaces.closeAll(root.surfaces)
            root.hideOverlay()
            CaptureService.beginSelection("record")
        }

        // Legacy handshake flow fed by scripts/capture.sh.
        function open_screenshot(): void {
            CaptureService.openScreenshot()
        }

        function open_record(): void {
            CaptureService.openRecord()
        }
    }

    IpcHandler {
        target: "apihub"

        function toggle(): void {
            if (root.apiHubEnabled)
                root.toggleSurface("apihub")
        }

        function open(): void {
            if (root.apiHubEnabled)
                root.openSurface("apihub")
        }

        function close(): void {
            root.closeSurface("apihub")
        }
    }

    IpcHandler {
        target: "capabilities"

        function status(): string {
            return Capabilities.statusJson()
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.toggleSurface("notifications")
        }

        function open(): void {
            root.openSurface("notifications")
        }

        function close(): void {
            root.closeSurface("notifications")
        }

        function clear(): void {
            Notifs.clearHistory()
        }

        function dnd(): void {
            Notifs.toggleDnd()
        }
    }

    IpcHandler {
        target: "controlcenter"

        function toggle(): void {
            root.toggleSurface("controlcenter")
        }

        function open(): void {
            root.openSurface("controlcenter")
        }

        function close(): void {
            root.closeSurface("controlcenter")
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleSurface("launcher")
        }

        function open(): void {
            root.openSurface("launcher")
        }

        function close(): void {
            root.closeSurface("launcher")
        }
    }

    IpcHandler {
        target: "powermenu"

        function toggle(): void {
            root.toggleSurface("powermenu")
        }

        function open(): void {
            root.openSurface("powermenu")
        }

        function close(): void {
            root.closeSurface("powermenu")
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.toggleSurface("clipboard")
        }

        function open(): void {
            root.openSurface("clipboard")
        }

        function close(): void {
            root.closeSurface("clipboard")
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            root.toggleSurface("wallpaper")
        }

        function open(): void {
            root.openSurface("wallpaper")
        }

        function close(): void {
            root.closeSurface("wallpaper")
        }
    }

    IpcHandler {
        target: "btpicker"

        function toggle(): void {
            root.toggleSurface("btpicker")
        }

        function open(): void {
            root.openSurface("btpicker")
        }

        function close(): void {
            root.closeSurface("btpicker")
        }
    }

    IpcHandler {
        target: "wifipicker"

        function toggle(): void {
            root.toggleSurface("wifipicker")
        }

        function open(): void {
            root.openSurface("wifipicker")
        }

        function close(): void {
            root.closeSurface("wifipicker")
        }
    }

    IpcHandler {
        target: "contextmenu"

        function toggle(): void {
            root.toggleSurface("contextmenu")
        }

        function open(): void {
            root.openSurface("contextmenu")
        }

        function close(): void {
            root.closeSurface("contextmenu")
        }
    }

    LazyLoader {
        id: overlayLoader
        active: false

        component: Overlay {
            visible: false
        }
    }

    WallpaperWindow { }

    BarWindow {
        onNotificationRequested:
            root.toggleSurface("notifications")

        onPowerMenuRequested:
            root.toggleSurface("powermenu")

        onWifiPickRequested:
            root.openSurface("wifipicker")

        onBluetoothPickRequested:
            root.openSurface("btpicker")
    }

    ApiHub {
        opened: root.apiHubOpen && root.apiHubEnabled
        onCloseRequested: root.closeSurface("apihub")
    }

    NotificationToasts { }

    NotificationCenter {
        opened: root.notificationCenterOpen
        onCloseRequested: root.closeSurface("notifications")
    }

    Launcher {
        opened: root.launcherOpen
        onCloseRequested: root.closeSurface("launcher")
    }

    PowerMenu {
        opened: root.powerMenuVisible
        onCloseRequested: root.closeSurface("powermenu")
    }

    ControlCenter {
        opened: root.controlCenterOpen
        onCloseRequested: root.closeSurface("controlcenter")

        onWifiPickRequested:
            root.openSurface("wifipicker")

        onBluetoothPickRequested:
            root.openSurface("btpicker")

        onClipboardRequested:
            root.openSurface("clipboard")

        onPowerMenuRequested:
            root.openSurface("powermenu")
    }

    WallpaperPicker {
        opened: root.wallpaperPickerOpen
        onCloseRequested: root.closeSurface("wallpaper")
    }

    ClipboardPicker {
        opened: root.clipboardPickerOpen
        onCloseRequested: root.closeSurface("clipboard")
    }

    BluetoothPicker {
        opened: root.bluetoothPickerOpen
        onCloseRequested: root.closeSurface("btpicker")
    }

    WifiPicker {
        opened: root.wifiPickerOpen
        onCloseRequested: root.closeSurface("wifipicker")
    }

    ContextMenu {
        opened: root.contextMenuOpen
        onCloseRequested: root.closeSurface("contextmenu")
    }

    CapturePopUp { }

    RegionSelector {
        active: CaptureService.selecting
        mode: CaptureService.selectionMode
        outputPath: CaptureService.selectionPath
        onCaptured: (path, geometry) => CaptureService.completeSelection(path, geometry)
        onCancelled: CaptureService.cancelSelection()
    }

    OSDWindow { }
}
