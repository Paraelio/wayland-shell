import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen region selector used by screenshots and recordings. Each screen
// shows a frozen screencopy; dragging selects a rectangle. The selected area is
// grabbed without any external tool and saved to `outputPath`.
Item {
    id: root

    property bool active: false
    property string mode: "screenshot"
    property string outputPath: ""

    signal captured(string path, string geometry)
    signal cancelled()

    function finish(path, geometry) {
        active = false;
        captured(path, geometry);
    }

    function cancel() {
        if (!active)
            return ;

        active = false;
        cancelled();
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: win

            required property var modelData
            // The frame is frozen before the dimming UI appears, so the capture
            // never contains the selector itself.
            property bool frozen: false
            property point origin: Qt.point(0, 0)
            property real selX: 0
            property real selY: 0
            property real selW: 0
            property real selH: 0

            function grabSelection() {
                console.log("[Capture] Source:", view.sourceSize);
                console.log("[Capture] View:", view.width, view.height);
                console.log("[Capture] Selection:", win.selX, win.selY, win.selW, win.selH);
                console.log("[Capture] Scale:", view.sourceSize.width / view.width, view.sourceSize.height / view.height);
                grabber.sourceRect = Qt.rect(win.selX, win.selY, win.selW, win.selH);
                grabber.scheduleUpdate();
                grabber.visible = true;
                grabber.grabToImage(function(result) {
                    grabber.visible = false;
                    const path = root.outputPath;
                    if (path.length === 0 || !result.saveToFile("file://" + path)) {
                        console.warn("[RegionSelector] could not save the capture");
                        root.cancel();
                        return ;
                    }
                    const gx = Math.round(win.modelData.x + win.selX);
                    const gy = Math.round(win.modelData.y + win.selY);
                    const geometry = Math.round(win.selW) + "x" + Math.round(win.selH) + "+" + gx + "+" + gy;
                    root.finish(path, geometry);
                });
            }

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "paraelio-shell-region-selector"
            WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            visible: root.active
            onVisibleChanged: {
                if (!visible) {
                    frozen = false;
                    selW = 0;
                    selH = 0;
                }
            }

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            ScreencopyView {
                id: view

                anchors.fill: parent
                captureSource: root.active ? win.modelData : null
                live: false
                paintCursor: false
                onHasContentChanged: {
                    console.log("[Capture] hasContent:", hasContent);
                    win.frozen = root.active && hasContent;
                }
                onStopped: {
                    console.warn("[Capture] Compositor stopped the capture stream");
                }
                Component.onCompleted: {
                    console.log("[Capture] ScreencopyView created");
                }
                Component.onDestruction: {
                    console.log("[Capture] ScreencopyView destroyed");
                }
            }

            // Dim everything except the selection with four rectangles.
            Rectangle {
                x: 0
                y: 0
                width: parent.width
                height: win.frozen ? win.selY : parent.height
                color: "#000000"
                opacity: 0.45
                visible: win.frozen
            }

            Rectangle {
                x: 0
                y: win.frozen ? win.selY + win.selH : 0
                width: parent.width
                height: parent.height - y
                color: "#000000"
                opacity: 0.45
                visible: win.frozen
            }

            Rectangle {
                x: 0
                y: win.frozen ? win.selY : 0
                width: win.frozen ? win.selX : 0
                height: win.frozen ? win.selH : 0
                color: "#000000"
                opacity: 0.45
                visible: win.frozen
            }

            Rectangle {
                x: win.frozen ? win.selX + win.selW : 0
                y: win.frozen ? win.selY : 0
                width: parent.width - x
                height: win.frozen ? win.selH : 0
                color: "#000000"
                opacity: 0.45
                visible: win.frozen
            }

            Rectangle {
                x: win.selX
                y: win.selY
                width: win.selW
                height: win.selH
                color: "transparent"
                border.width: 2
                border.color: "#ffffff"
                visible: win.frozen && win.selW > 0 && win.selH > 0
            }

            Rectangle {
                width: hint.implicitWidth + 24
                height: 30
                radius: 8
                color: Qt.rgba(0, 0, 0, 0.65)
                visible: win.frozen

                anchors {
                    horizontalCenter: parent.horizontalCenter
                    top: parent.top
                    topMargin: 24
                }

                Text {
                    id: hint

                    anchors.centerIn: parent
                    text: root.mode === "record" ? "Drag to select the recording area · Esc to cancel" : "Drag to select the area · Esc to cancel"
                    color: "#ffffff"
                    font.family: "Noto Sans"
                    font.pixelSize: 12
                }

            }

            MouseArea {
                id: area

                anchors.fill: parent
                enabled: win.frozen
                focus: win.frozen
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.CrossCursor
                Keys.onEscapePressed: root.cancel()
                onPressed: (mouse) => {
                    win.origin = Qt.point(mouse.x, mouse.y);
                    win.selX = mouse.x;
                    win.selY = mouse.y;
                    win.selW = 0;
                    win.selH = 0;
                }
                onPositionChanged: (mouse) => {
                    if (!pressed)
                        return ;

                    win.selX = Math.max(0, Math.min(win.origin.x, mouse.x));
                    win.selY = Math.max(0, Math.min(win.origin.y, mouse.y));
                    win.selW = Math.min(width, Math.abs(mouse.x - win.origin.x));
                    win.selH = Math.min(height, Math.abs(mouse.y - win.origin.y));
                }
                onReleased: {
                    if (win.selW < 4 || win.selH < 4)
                        return ;

                    grabSelection();
                }
            }

            // Renders exactly the selected region of the frozen frame so it can
            // be grabbed as an image. It sits over the same pixels, so it is
            // visually indistinguishable while it is being captured.
            ShaderEffectSource {
                id: grabber

                sourceItem: view
                live: false
                visible: false
                x: win.selX
                y: win.selY
                width: Math.max(1, win.selW)
                height: Math.max(1, win.selH)
            }

        }

    }

}
