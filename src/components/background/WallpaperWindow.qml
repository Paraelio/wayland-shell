import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"

// Background surface for the selected wallpaper. It needs no external daemon.
//
// Two images are enough for a crossfade:
//   baseImage    - the wallpaper that is already committed.
//   overlayImage - the candidate being loaded or faded in.
// The overlay is only faded in after it reports Image.Ready, and the base is
// only replaced once the overlay has finished. A failed candidate leaves the
// base untouched.
PanelWindow {
    id: root

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "paraelio-shell-wallpaper"

    // Do not cover an existing desktop wallpaper with a black surface when
    // Paraelio Shell has no wallpaper selected yet.
    visible: Config.modules.wallpaper
             && (root.displayedPath.length > 0 || root.requestedPath.length > 0)

    property string displayedPath: ""
    property string loadingPath: ""
    property string requestedPath: ""
    // "idle" | "loading" | "fading" | "swapping"
    property string phase: "idle"

    // Load textures at the physical resolution needed by this surface instead
    // of decoding a full 4K/8K source.
    readonly property int textureWidth: Math.max(1, Math.round(width * devicePixelRatio))
    readonly property int textureHeight: Math.max(1, Math.round(height * devicePixelRatio))

    function sourceFor(path) {
        return path.length > 0 ? "file://" + path : ""
    }

    function handleRequest(path) {
        if (path.length === 0)
            return

        requestedPath = path

        if (path === displayedPath) {
            // The service reverted a failed request to the committed image.
            if (phase === "loading" || phase === "fading") {
                loadTimer.stop()
                fadeAnimation.stop()
                overlayImage.source = ""
                overlayImage.opacity = 0
                loadingPath = ""
                phase = "idle"
            } else if (phase === "idle") {
                Wallpapers.markDisplayed(path)
            }
            return
        }

        if (phase === "swapping")
            return       // The latest request is picked up after the swap.

        if (path === loadingPath && (phase === "loading" || phase === "fading"))
            return

        startLoad(path)
    }

    function startLoad(path) {
        loadTimer.stop()
        fadeAnimation.stop()
        loadingPath = path
        overlayImage.opacity = 0
        overlayImage.source = sourceFor(path)
        phase = "loading"
        loadTimer.restart()
        maybeStartFade()
    }

    function maybeStartFade() {
        if (phase !== "loading")
            return
        if (overlayImage.status !== Image.Ready)
            return
        if (String(overlayImage.source) !== sourceFor(loadingPath))
            return

        loadTimer.stop()
        phase = "fading"
        Wallpapers.markTransitionStarted(loadingPath)
        if (Wallpapers.activeCrossfadeDuration <= 0) {
            // A disabled transition still has to complete the state machine.
            overlayImage.opacity = 1
            finishFade()
            return
        }
        fadeAnimation.duration = Wallpapers.activeCrossfadeDuration
        fadeAnimation.restart()
    }

    function maybeFailLoad() {
        if (phase !== "loading" && phase !== "fading")
            return
        if (overlayImage.status !== Image.Error)
            return
        if (String(overlayImage.source) !== sourceFor(loadingPath))
            return

        const failed = loadingPath
        loadTimer.stop()
        fadeAnimation.stop()
        loadingPath = ""
        overlayImage.source = ""
        overlayImage.opacity = 0
        phase = "idle"
        requestedPath = Wallpapers.appliedPath
        Wallpapers.reportDisplayFailed(failed, "Could not load " + failed)
    }

    function finishFade() {
        if (phase !== "fading")
            return
        displayedPath = loadingPath
        phase = "swapping"
        maybeFinishSwap()
    }

    function maybeFinishSwap() {
        if (phase !== "swapping")
            return
        if (baseImage.status !== Image.Ready)
            return

        overlayImage.source = ""
        overlayImage.opacity = 0
        loadingPath = ""
        phase = "idle"
        Wallpapers.markDisplayed(displayedPath)

        if (requestedPath.length > 0 && requestedPath !== displayedPath)
            Qt.callLater(() => root.startLoad(root.requestedPath))
    }

    Component.onCompleted: handleRequest(Wallpapers.requestedPath)

    Connections {
        target: Wallpapers
        function onRequestedPathChanged() {
            root.handleRequest(Wallpapers.requestedPath)
        }
    }

    Image {
        id: baseImage
        anchors.fill: parent
        source: root.sourceFor(root.displayedPath)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: root.textureWidth
        sourceSize.height: root.textureHeight
        onStatusChanged: root.maybeFinishSwap()
    }

    Image {
        id: overlayImage
        anchors.fill: parent
        source: ""
        opacity: 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: root.textureWidth
        sourceSize.height: root.textureHeight
        onStatusChanged: {
            root.maybeStartFade()
            root.maybeFailLoad()
        }
    }

    NumberAnimation {
        id: fadeAnimation
        target: overlayImage
        property: "opacity"
        from: 0
        to: 1
        easing.type: Easing.InOutQuad
        onFinished: root.finishFade()
    }

    Timer {
        id: loadTimer
        interval: 25000
        onTriggered: {
            if (root.phase !== "loading" && root.phase !== "fading")
                return
            const failed = root.loadingPath
            loadTimer.stop()
            fadeAnimation.stop()
            root.loadingPath = ""
            overlayImage.source = ""
            overlayImage.opacity = 0
            root.phase = "idle"
            root.requestedPath = Wallpapers.appliedPath
            Wallpapers.reportDisplayFailed(failed, "Timed out loading " + failed)
        }
    }
}
