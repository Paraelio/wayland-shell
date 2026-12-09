import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import QtQuick.Effects
import "../../services"

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-bt-picker"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.Exclusive
                                : WlrKeyboardFocus.None

    visible: opened

    property int selectedIndex: 0
    readonly property int listHeight: Math.min(BTDevices.filtered.length * 52, 400)
    readonly property int cardHeight: Math.min(620, 130 + listHeight)

    onOpenedChanged: {
        if (opened) {
            BTDevices.filter = ""
            BTDevices.refresh()
            selectedIndex = 0
            search.text = ""
            Qt.callLater(() => search.forceActiveFocus())
        } else {
            if (BTDevices.scanning) BTDevices.toggleScan()
        }
    }

    onSelectedIndexChanged: {
        if (selectedIndex >= 0 && selectedIndex < listView.count)
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function activateSelected() {
        const d = BTDevices.filtered[selectedIndex]
        if (!d) return
        if (d.connected) BTDevices.disconnect(d.mac)
        else if (d.paired) BTDevices.connect(d.mac)
        else BTDevices.pair(d.mac)
    }

    function moveSelection(delta) {
        if (BTDevices.filtered.length === 0) return
        selectedIndex = Math.max(0, Math.min(BTDevices.filtered.length - 1,
                                            selectedIndex + delta))
    }

    function iconFor(icon) {
        switch (icon) {
            case "audio-headphones":
            case "audio-headset": return "\uf025"
            case "audio-card":    return "\uf028"
            case "input-keyboard": return "\uf11c"
            case "input-mouse":   return "\uf1e6"
            case "input-gaming":  return "\uf11b"
            case "phone":         return "\uf10b"
            default:              return "\uf293"
        }
    }

    Item {
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
                topMargin: 120
            }
            width: 560
            height: root.cardHeight
            radius: 18
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            Behavior on height {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.7
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 8
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Bluetooth"
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: Theme.fontXl
                        font.weight: Font.DemiBold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: 100
                        Layout.preferredHeight: 28
                        radius: 14
                        color: BTDevices.scanning
                               ? Theme.alpha(Theme.blue, 0.32)
                               : (scanHover.hovered
                                  ? Theme.alpha(Theme.blue, 0.20)
                                  : Theme.alpha(Theme.blue, 0.12))

                        Text {
                            anchors.centerIn: parent
                            text: BTDevices.scanning ? "Stop scan" : "Scan"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                        }

                        HoverHandler { id: scanHover }
                        TapHandler { onTapped: BTDevices.toggleScan() }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: closeHover.hovered
                               ? Theme.alpha(Theme.text, 0.15)
                               : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.text
                            font.pixelSize: 18
                        }

                        HoverHandler { id: closeHover }
                        TapHandler { onTapped: root.closeRequested() }
                    }
                }

                                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 10
                    color: Theme.alpha(Theme.text, 0.05)
                    border.width: 1
                    border.color: search.activeFocus
                                  ? Theme.alpha(Theme.blue, 0.55)
                                  : Theme.alpha(Theme.text, 0.1)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Text {
                            text: "\uf002"
                            color: Theme.alpha(Theme.text, 0.5)
                            font.family: Theme.nerdFont
                            font.pixelSize: 14
                        }

                        TextInput {
                            id: search
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 14
                            selectionColor: Theme.alpha(Theme.blue, 0.4)
                            selectedTextColor: Theme.text
                            clip: true
                            focus: true
                            activeFocusOnTab: true

                            onTextChanged: {
                                BTDevices.filter = text
                                root.selectedIndex = 0
                            }

                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: (event) => {
                                switch (event.key) {
                                    case Qt.Key_Up:
                                        root.moveSelection(-1); event.accepted = true; break
                                    case Qt.Key_Down:
                                        root.moveSelection(1); event.accepted = true; break
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        root.activateSelected(); event.accepted = true; break
                                    case Qt.Key_Escape:
                                        root.closeRequested(); event.accepted = true; break
                                }
                            }
                        }
                    }

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: 32
                            verticalCenter: parent.verticalCenter
                        }
                        text: "Filter devices..."
                        color: Theme.alpha(Theme.text, 0.35)
                        font.family: "Noto Sans"
                        font.pixelSize: 13
                        visible: search.text.length === 0
                    }
                }

                ListView {
                    id: listView
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.listHeight
                    clip: true
                    spacing: 2
                    model: BTDevices.filtered
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property string displayName:
                            modelData.alias || modelData.name || modelData.mac
                        readonly property string status: {
                            if (modelData.connected) return "Connected"
                            if (modelData.paired) return "Paired"
                            return "Available"
                        }
                        readonly property color statusColor: {
                            if (modelData.connected) return Theme.green
                            if (modelData.paired) return Theme.yellow
                            return Theme.alpha(Theme.text, 0.4)
                        }

                        width: listView.width
                        height: 48
                        radius: 8
                        color: isSelected
                               ? Theme.alpha(Theme.blue, 0.18)
                               : (hover.hovered
                                  ? Theme.alpha(Theme.text, 0.06)
                                  : "transparent")
                        border.width: isSelected ? 1 : 0
                        border.color: Theme.alpha(Theme.blue, 0.4)

                        Behavior on color { ColorAnimation { duration: 80 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 6
                                color: modelData.connected
                                       ? Theme.alpha(Theme.blue, 0.28)
                                       : Theme.alpha(Theme.text, 0.08)

                                Text {
                                    anchors.centerIn: parent
                                    text: root.iconFor(modelData.icon)
                                    color: modelData.connected
                                           ? Theme.blue
                                           : Theme.alpha(Theme.text, 0.7)
                                    font.family: Theme.nerdFont
                                    font.pixelSize: 14
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: displayName
                                    color: isSelected
                                           ? Theme.text
                                           : Theme.alpha(Theme.text, 0.9)
                                    font.family: "Noto Sans"
                                    font.pixelSize: 12
                                    font.weight: modelData.connected
                                                 ? Font.DemiBold
                                                 : Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: status + " · " + modelData.mac
                                    color: statusColor
                                    font.family: "Noto Sans"
                                    font.pixelSize: 9
                                }
                            }
                        }

                        HoverHandler {
                            id: hover
                            onHoveredChanged: if (hovered) root.selectedIndex = index
                        }

                        TapHandler {
                            onTapped: {
                                root.selectedIndex = index
                                root.activateSelected()
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: BTDevices.filtered.length === 0
                        text: BTDevices.loading
                              ? "Carregando..."
                              : "Nenhum dispositivo. Use \"Scan\"."
                        color: Theme.alpha(Theme.text, 0.4)
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Enter to connect/disconnect · Esc to close"
                    color: Theme.alpha(Theme.text, 0.3)
                    font.family: "Noto Sans"
                    font.pixelSize: 10
                }
            }
        }
    }
}