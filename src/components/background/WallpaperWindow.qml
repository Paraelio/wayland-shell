import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"

// Background surface for the selected wallpaper. It needs no external daemon.
PanelWindow {
    id: root

    anchors { top: true; left: true; right: true; bottom: true }
    color: "#000000"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickmuse-wallpaper"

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
