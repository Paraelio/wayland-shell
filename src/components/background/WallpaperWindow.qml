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

    property string shownPath: ""
    property string previousPath: ""
    property bool fading: false

    Component.onCompleted: shownPath = Wallpapers.appliedPath

    Connections {
        target: Wallpapers
        function onAppliedPathChanged() {
            const next = Wallpapers.appliedPath
            if (next === root.shownPath)
                return

            root.previousPath = root.shownPath
            root.shownPath = next
            root.fading = next.length > 0
            currentImage.opacity = 0
            if (root.fading)
                fadeAnimation.restart()
            else
                root.previousPath = ""
        }
    }

    Image {
        id: previousImage
        anchors.fill: parent
        source: root.previousPath.length > 0 ? "file://" + root.previousPath : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: root.fading
    }

    Image {
        id: currentImage
        anchors.fill: parent
        source: root.shownPath.length > 0 ? "file://" + root.shownPath : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        opacity: 1
    }

    NumberAnimation {
        id: fadeAnimation
        target: currentImage
        property: "opacity"
        from: 0
        to: 1
        duration: 720
        easing.type: Easing.InOutQuad
        onFinished: {
            root.fading = false
            root.previousPath = ""
        }
    }
}
