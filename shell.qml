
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

ShellRoot {
    id: root

    property bool powerMenuVisible: false
    property bool notificationCenterOpen: false
    property bool controlCenterOpen: false
    property bool launcherOpen: false
    property bool clipboardPickerOpen: false
    property bool bluetoothPickerOpen: false
    property bool wifiPickerOpen: false
    property bool wallpaperPickerOpen: false
    property bool contextMenuOpen: false
    property bool apiHubOpen: false
    readonly property bool apiHubEnabled: Config.modules.apiHub

    // Controle do overlay sob demanda
    property bool overlayPendingShow: false

    function showOverlay(): void {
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
            if (overlayLoader.item)
                overlayLoader.item.visible = false

            root.overlayPendingShow = false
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
                root.apiHubOpen = !root.apiHubOpen
        }

        function open(): void {
            if (root.apiHubEnabled)
                root.apiHubOpen = true
        }

        function close(): void {
            root.apiHubOpen = false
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
            root.notificationCenterOpen = !root.notificationCenterOpen
        }

        function open(): void {
            root.notificationCenterOpen = true
        }

        function close(): void {
            root.notificationCenterOpen = false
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
            root.controlCenterOpen = !root.controlCenterOpen
        }

        function open(): void {
            root.controlCenterOpen = true
        }

        function close(): void {
            root.controlCenterOpen = false
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.launcherOpen = !root.launcherOpen
        }

        function open(): void {
            root.launcherOpen = true
        }

        function close(): void {
            root.launcherOpen = false
        }
    }

    IpcHandler {
        target: "powermenu"

        function toggle(): void {
            root.powerMenuVisible = !root.powerMenuVisible
        }

        function open(): void {
            root.powerMenuVisible = true
        }

        function close(): void {
            root.powerMenuVisible = false
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.clipboardPickerOpen = !root.clipboardPickerOpen
        }

        function open(): void {
            root.clipboardPickerOpen = true
        }

        function close(): void {
            root.clipboardPickerOpen = false
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            root.wallpaperPickerOpen = !root.wallpaperPickerOpen
        }

        function open(): void {
            root.wallpaperPickerOpen = true
        }

        function close(): void {
            root.wallpaperPickerOpen = false
        }
    }

    IpcHandler {
        target: "btpicker"

        function toggle(): void {
            root.bluetoothPickerOpen = !root.bluetoothPickerOpen
        }

        function open(): void {
            root.bluetoothPickerOpen = true
        }

        function close(): void {
            root.bluetoothPickerOpen = false
        }
    }

    IpcHandler {
        target: "wifipicker"

        function toggle(): void {
            root.wifiPickerOpen = !root.wifiPickerOpen
        }

        function open(): void {
            root.wifiPickerOpen = true
        }

        function close(): void {
            root.wifiPickerOpen = false
        }
    }

    IpcHandler {
        target: "contextmenu"

        function toggle(): void {
            root.contextMenuOpen = !root.contextMenuOpen
        }

        function open(): void {
            root.contextMenuOpen = true
        }

        function close(): void {
            root.contextMenuOpen = false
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
            root.notificationCenterOpen = !root.notificationCenterOpen

        onPowerMenuRequested:
            root.powerMenuVisible = !root.powerMenuVisible

        onWifiPickRequested: {
            root.controlCenterOpen = false
            root.bluetoothPickerOpen = false
            root.clipboardPickerOpen = false
            root.wifiPickerOpen = true
        }

        onBluetoothPickRequested: {
            root.controlCenterOpen = false
            root.wifiPickerOpen = false
            root.clipboardPickerOpen = false
            root.bluetoothPickerOpen = true
        }
    }

    ApiHub {
        opened: root.apiHubOpen && root.apiHubEnabled
        onCloseRequested: root.apiHubOpen = false
    }

    NotificationToasts { }

    NotificationCenter {
        opened: root.notificationCenterOpen
        onCloseRequested: root.notificationCenterOpen = false
    }

    Launcher {
        opened: root.launcherOpen
        onCloseRequested: root.launcherOpen = false
    }

    PowerMenu {
        opened: root.powerMenuVisible
        onCloseRequested: root.powerMenuVisible = false
    }

    ControlCenter {
        opened: root.controlCenterOpen
        onCloseRequested: root.controlCenterOpen = false

        onWifiPickRequested: {
            root.controlCenterOpen = false
            root.wifiPickerOpen = true
        }

        onBluetoothPickRequested: {
            root.controlCenterOpen = false
            root.bluetoothPickerOpen = true
        }

        onClipboardRequested: {
            root.controlCenterOpen = false
            root.clipboardPickerOpen = true
        }

        onPowerMenuRequested: {
            root.controlCenterOpen = false
            root.powerMenuVisible = true
        }
    }

    WallpaperPicker {
        opened: root.wallpaperPickerOpen
        onCloseRequested: root.wallpaperPickerOpen = false
    }

    ClipboardPicker {
        opened: root.clipboardPickerOpen
        onCloseRequested: root.clipboardPickerOpen = false
    }

    BluetoothPicker {
        opened: root.bluetoothPickerOpen
        onCloseRequested: root.bluetoothPickerOpen = false
    }

    WifiPicker {
        opened: root.wifiPickerOpen
        onCloseRequested: root.wifiPickerOpen = false
    }

    ContextMenu {
        opened: root.contextMenuOpen
        onCloseRequested: root.contextMenuOpen = false
    }

    CapturePopUp { }

    OSDWindow { }
}
