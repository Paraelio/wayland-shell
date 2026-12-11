import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../services"

Item {
    id: root

    property int persistentCount: 4

    implicitWidth: contentRow.implicitWidth
    implicitHeight: contentRow.implicitHeight

    readonly property var displayedIds: {
        const n = root.persistentCount > 0 ? root.persistentCount : 4
        const ids = []
        for (let i = 1; i <= n; i++) ids.push(i)

        const wsList = Hyprland.workspaces?.values ?? []
        for (let i = 0; i < wsList.length; i++) {
            const w = wsList[i]
            if (w && typeof w.id === "number" && w.id > n && ids.indexOf(w.id) === -1) {
                ids.push(w.id)
            }
        }
        return ids
    }
    function switchWorkspace(target): void {
    const workspace = String(target);

    Hyprland.dispatch(
        Hyprland.usingLua
            ? "hl.dsp.focus({ workspace = " 
                + JSON.stringify(workspace) + " })"
            : "workspace " + workspace
    );
}
    Row {
        id: contentRow
        anchors.fill: parent
        spacing: Math.round(4 * Theme.barScale)

        Repeater {
            model: root.displayedIds

            Rectangle {
                required property int modelData

                readonly property var ws: {
                    const wsList = Hyprland.workspaces?.values ?? []
                    for (let i = 0; i < wsList.length; i++) {
                        if (wsList[i].id === modelData) return wsList[i]
                    }
                    return null
                }
                readonly property bool active: modelData === Hyprland.focusedWorkspace?.id
                readonly property bool occupied: {
                    if (!ws || !ws.toplevels) return false
                    const tl = ws.toplevels.values ?? ws.toplevels
                    return tl && tl.length > 0
                }
                readonly property bool urgent: ws ? (ws.urgent === true) : false

                readonly property string icon:
                    Theme.workspaceIcons[String(modelData)] ?? Theme.workspaceDefaultIcon

                width: Theme.workspaceSize
                height: Theme.workspaceSize
                radius: Math.round(8 * Theme.barScale)
                color: urgent
                       ? Theme.wsUrgent
                       : active
                         ? Theme.wsActiveBg
                         : (wsMouse.containsMouse ? Theme.surface0 : "transparent")
                border.width: active && !urgent ? 1 : 0
                border.color: Theme.alpha(Theme.wsActive, 0.35)

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: icon
                    color: urgent
                           ? Theme.wsUrgentFg
                           : active
                             ? Theme.wsActive
                             : (occupied ? Theme.wsNormal : Theme.wsEmpty)
                    font.family: Theme.nerdFont
                    font.pixelSize: Math.round(Theme.fontMd * 0.95)
                    font.weight: active ? Font.Bold : Font.Medium
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.switchWorkspace(modelData)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            root.switchWorkspace(
    wheel.angleDelta.y > 0 ? "e+1" : "e-1"
)
        }
    }
}