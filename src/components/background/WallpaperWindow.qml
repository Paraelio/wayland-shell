import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"

// Background surface for the selected wallpaper. It needs no external daemon.
PanelWindow {
    id: root

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickmuse-wallpaper"

    // Do not cover an existing desktop wallpaper with a black surface when
    // QuickMuse has no wallpaper selected yet.
    visible: Config.modules.wallpaper && Wallpapers.appliedPath.length > 0

    Image {
        anchors.fill: parent
        source: Wallpapers.appliedPath.length > 0
                ? "file://" + Wallpapers.appliedPath
                : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
    }
}
