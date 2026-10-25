import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "."

PanelWindow {
    id: root

    anchors.top: true
    anchors.right: true
    margins.top: Theme.barHeight + 8
    margins.right: 16
    
    // A janela terá exatamente o tamanho da lista de toasts
    implicitWidth: 340
    implicitHeight: contentColumn.implicitHeight
    
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    
    // MÁGICA AQUI: A janela só existe na tela se houver notificações ativas.
    // Assim, ela não bloqueia os cliques do mouse no resto do sistema.
    visible: Notifs.active.length > 0

    Column {
        id: contentColumn
        anchors.fill: parent
        spacing: 10
        
        Repeater {
            model: Notifs.active
            NotificationToast {
                required property var modelData
                notification: modelData
            }
        }
    }
}