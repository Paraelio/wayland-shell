import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "."

PanelWindow {
    id: root

    readonly property real uiScale: Theme.barScale / 1.25
    readonly property int animationDuration: Config.notifications.animationDuration

    property bool keepVisible: false
    property real keptHeight: 0

    anchors.top: true
    anchors.right: true
    margins.top: Theme.barHeight + 8
    margins.right: 16

    implicitWidth: Math.round(340 * uiScale)
    implicitHeight: Math.max(0, toastList.count > 0 ? toastList.contentHeight : keptHeight)

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // The window exists only while there are toasts (or while the last one is
    // animating out), so it never blocks pointer input when empty.
    visible: toastList.count > 0 || keepVisible

    ListView {
        id: toastList
        width: parent.width
        height: contentHeight
        spacing: Math.round(10 * root.uiScale)
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        clip: false
        model: Notifs.active

        add: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: root.animationDuration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "x"
                from: Math.round(24 * root.uiScale)
                to: 0
                duration: root.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        remove: Transition {
            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    to: 0
                    duration: root.animationDuration
                    easing.type: Easing.InCubic
                }
                NumberAnimation {
                    property: "x"
                    to: Math.round(24 * root.uiScale)
                    duration: root.animationDuration
                    easing.type: Easing.InCubic
                }
            }
        }

        displaced: Transition {
            NumberAnimation {
                properties: "y"
                duration: root.animationDuration
                easing.type: Easing.OutCubic
            }
        }

        delegate: NotificationCard {
            required property var modelData
            required property int index

            width: toastList.width
            notification: modelData
            elevated: true
            showClose: true
            showTimestamp: false

            onDismissed: Notifs.dismissById(modelData.id)
            onDefaultActivated: Notifs.activate(modelData.id)
            onActionActivated: identifier => Notifs.invokeAction(modelData.id, identifier)
            onHoverChanged: hovered => {
                if (hovered)
                    Notifs.pauseExpiry(modelData.id);
                else
                    Notifs.resumeExpiry(modelData.id);
            }
        }

        onCountChanged: {
            if (count > 0) {
                root.keepVisible = true;
                root.keptHeight = contentHeight;
                hideTimer.stop();
            } else if (root.animationDuration > 0) {
                root.keepVisible = true;
                hideTimer.restart();
            } else {
                root.keepVisible = false;
            }
        }

        onContentHeightChanged: {
            if (count > 0)
                root.keptHeight = contentHeight;
        }
    }

    Timer {
        id: hideTimer
        interval: Math.max(1, root.animationDuration + 40)
        onTriggered: root.keepVisible = false
    }
}
