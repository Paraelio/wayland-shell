import QtQml
import Quickshell
import Quickshell.Io
import "src/components/apihub"
import "src/components/background"
import "src/components/bar"
import "src/components/cc"
import "src/components/launcher"
import "src/components/menus"
import "src/components/notifications"
import "src/components/osd"
import "src/components/overlay"
import "src/components/pickers"
import "src/components/printsc"
import "src/components/settings"
import "src/lib/surfaces.js" as Surfaces
import "src/services"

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
    readonly property bool settingsOpen: Surfaces.isOpen(surfaces, "settings")
    readonly property bool apiHubEnabled: Config.modules.apiHub
    // Controle do overlay sob demanda
    property bool overlayPendingShow: false

    function openSurface(name) {
        hideOverlay();
        surfaces = Surfaces.open(surfaces, name);
    }

    function closeSurface(name) {
        surfaces = Surfaces.close(surfaces, name);
    }

    function toggleSurface(name) {
        if (Surfaces.isOpen(surfaces, name))
            closeSurface(name);
        else
            openSurface(name);
    }

    function hideOverlay() {
        if (overlayLoader.item)
            overlayLoader.item.visible = false;

        overlayPendingShow = false;
    }

    function showOverlay() {
        surfaces = Surfaces.closeAll(surfaces);
        overlayPendingShow = true;
        overlayLoader.active = true;
        const o = overlayLoader.item;
        if (o) {
            o.prepareShow();
            o.visible = true;
            overlayPendingShow = false;
        }
    }

    function toggleOverlay() {
        const o = overlayLoader.item;
        if (!o) {
            showOverlay();
            return ;
        }
        if (o.visible) {
            o.visible = false;
        } else {
            o.prepareShow();
            o.visible = true;
        }
    }

    Connections {
        function onItemChanged() {
            const o = overlayLoader.item;
            if (!o || !root.overlayPendingShow)
                return ;

            o.prepareShow();
            o.visible = true;
            root.overlayPendingShow = false;
        }

        target: overlayLoader
    }

    IpcHandler {
        function toggle() {
            root.toggleOverlay();
        }

        function show() {
            root.showOverlay();
        }

        function hide() {
            root.hideOverlay();
        }

        function next() {
            if (overlayLoader.item)
                overlayLoader.item.invokeNext();

        }

        function previous() {
            if (overlayLoader.item)
                overlayLoader.item.invokePrevious();

        }

        function playpause() {
            if (overlayLoader.item)
                overlayLoader.item.invokePlayPause();

        }

        function shuffle() {
            if (overlayLoader.item)
                overlayLoader.item.invokeShuffle();

        }

        function queue() {
            if (overlayLoader.item)
                overlayLoader.item.invokeQueue();

        }

        function status() : string {
            if (!overlayLoader.item)
                return "{\"running\":false}";

            return overlayLoader.item.debugStatus();
        }

        target: "overlay"
    }

    IpcHandler {
        // Native region selection, no grim/slurp.
        function screenshot() {
            root.surfaces = Surfaces.closeAll(root.surfaces);
            root.hideOverlay();
            CaptureService.beginSelection("screenshot");
        }

        function record() {
            root.surfaces = Surfaces.closeAll(root.surfaces);
            root.hideOverlay();
            CaptureService.beginSelection("record");
        }

        // Legacy handshake flow fed by scripts/capture.sh.
        function open_screenshot() {
            CaptureService.openScreenshot();
        }

        function open_record() {
            CaptureService.openRecord();
        }

        target: "capture"
    }

    IpcHandler {
        function toggle() {
            if (root.apiHubEnabled)
                root.toggleSurface("apihub");

        }

        function open() {
            if (root.apiHubEnabled)
                root.openSurface("apihub");

        }

        function close() {
            root.closeSurface("apihub");
        }

        target: "apihub"
    }

    IpcHandler {
        function status() : string {
            return Capabilities.statusJson();
        }

        target: "capabilities"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("notifications");
        }

        function open() {
            root.openSurface("notifications");
        }

        function close() {
            root.closeSurface("notifications");
        }

        function clear() {
            Notifs.clearHistory();
        }

        function dnd() {
            Notifs.toggleDnd();
        }

        target: "notifications"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("controlcenter");
        }

        function open() {
            root.openSurface("controlcenter");
        }

        function close() {
            root.closeSurface("controlcenter");
        }

        target: "controlcenter"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("launcher");
        }

        function open() {
            root.openSurface("launcher");
        }

        function close() {
            root.closeSurface("launcher");
        }

        target: "launcher"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("powermenu");
        }

        function open() {
            root.openSurface("powermenu");
        }

        function close() {
            root.closeSurface("powermenu");
        }

        target: "powermenu"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("clipboard");
        }

        function open() {
            root.openSurface("clipboard");
        }

        function close() {
            root.closeSurface("clipboard");
        }

        target: "clipboard"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("wallpaper");
        }

        function open() {
            root.openSurface("wallpaper");
        }

        function close() {
            root.closeSurface("wallpaper");
        }

        target: "wallpaper"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("btpicker");
        }

        function open() {
            root.openSurface("btpicker");
        }

        function close() {
            root.closeSurface("btpicker");
        }

        target: "btpicker"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("wifipicker");
        }

        function open() {
            root.openSurface("wifipicker");
        }

        function close() {
            root.closeSurface("wifipicker");
        }

        target: "wifipicker"
    }

    IpcHandler {
        function toggle() {
            if (SddmService.enabled)
                root.toggleSurface("settings");
        }

        function open() {
            if (SddmService.enabled)
                root.openSurface("settings");
        }

        function close() {
            root.closeSurface("settings");
        }

        function status(): string {
            return SddmService.statusJson();
        }

        target: "settings"
    }

    IpcHandler {
        function toggle() {
            root.toggleSurface("contextmenu");
        }

        function open() {
            root.openSurface("contextmenu");
        }

        function close() {
            root.closeSurface("contextmenu");
        }

        target: "contextmenu"
    }

    LazyLoader {
        id: overlayLoader

        active: false

        component: Overlay {
            visible: false
        }

    }

    WallpaperWindow {
    }

    BarWindow {
        onNotificationRequested: root.toggleSurface("notifications")
        onPowerMenuRequested: root.toggleSurface("powermenu")
        onWifiPickRequested: root.openSurface("wifipicker")
        onBluetoothPickRequested: root.openSurface("btpicker")
    }

    ApiHub {
        opened: root.apiHubOpen && root.apiHubEnabled
        onCloseRequested: root.closeSurface("apihub")
    }

    NotificationToasts {
    }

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
        onWifiPickRequested: root.openSurface("wifipicker")
        onBluetoothPickRequested: root.openSurface("btpicker")
        onClipboardRequested: root.openSurface("clipboard")
        onPowerMenuRequested: root.openSurface("powermenu")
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

    SettingsPanel {
        opened: root.settingsOpen
        onCloseRequested: root.closeSurface("settings")
    }

    CapturePopUp {
    }

    LazyLoader {
        active: CaptureService.selecting

        component: RegionSelector {
            active: CaptureService.selecting
            mode: CaptureService.selectionMode
            outputPath: CaptureService.selectionPath
            onCaptured: (path, geometry) => {
                CaptureService.completeSelection(path, geometry);
            }
            onCancelled: CaptureService.cancelSelection()
        }

    }

    OSDWindow {
    }

}
