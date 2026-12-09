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
    WlrLayershell.namespace: "paraelio-shell-wifi-picker"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.Exclusive
                                : WlrKeyboardFocus.None

    visible: opened

    property int selectedIndex: 0
    property bool passwordMode: false
    property string pendingSsid: ""

    readonly property int listHeight: Math.min(WifiNetworks.filtered.length * 48, 380)
    readonly property int cardHeight: passwordMode
        ? 280
        : Math.min(620, 130 + listHeight)

    onOpenedChanged: {
        if (opened) {
            WifiNetworks.filter = ""
            WifiNetworks.refresh()
            selectedIndex = 0
            passwordMode = false
            pendingSsid = ""
            search.text = ""
            Qt.callLater(() => search.forceActiveFocus())
        }
    }

    onSelectedIndexChanged: {
        if (selectedIndex >= 0 && selectedIndex < listView.count)
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function activateSelected() {
        const n = WifiNetworks.filtered[selectedIndex]
        if (!n) return

        if (n.inUse) {
            WifiNetworks.disconnect(n.ssid)
            return
        }

        const secured = n.security && n.security !== "OPEN"
        if (!secured) {
            WifiNetworks.connect(n.ssid, "")
            return
        }

        
        if (WifiNetworks.isSaved(n.ssid)) {
            WifiNetworks.connect(n.ssid, "")
            return
        }

        
        pendingSsid = n.ssid
        passwordMode = true
        Qt.callLater(() => passwordField.forceActiveFocus())
    }

    function submitPassword() {
        if (pendingSsid.length === 0) return
        WifiNetworks.connect(pendingSsid, passwordField.text)
        passwordMode = false
        pendingSsid = ""
        passwordField.text = ""
    }

    function moveSelection(delta) {
        if (WifiNetworks.filtered.length === 0) return
        selectedIndex = Math.max(0, Math.min(WifiNetworks.filtered.length - 1,
                                            selectedIndex + delta))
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
                        text: "WiFi"
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: Theme.fontXl
                        font.weight: Font.DemiBold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: 90
                        Layout.preferredHeight: 28
                        radius: 14
                        color: scanHover.hovered
                               ? Theme.alpha(Theme.blue, 0.20)
                               : Theme.alpha(Theme.blue, 0.12)

                        Text {
                            anchors.centerIn: parent
                            text: "Scan"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                        }

                        HoverHandler { id: scanHover }
                        TapHandler { onTapped: WifiNetworks.refresh() }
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

                
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    spacing: 8
                    visible: root.passwordMode

                    Text {
                        Layout.fillWidth: true
                        text: "Senha para \"" + root.pendingSsid + "\""
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        radius: 10
                        color: Theme.alpha(Theme.text, 0.05)
                        border.width: 1
                        border.color: Theme.alpha(Theme.blue, 0.55)

                        TextInput {
                            id: passwordField
                            anchors.fill: parent
                            anchors.margins: 10
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 14
                            selectionColor: Theme.alpha(Theme.blue, 0.4)
                            selectedTextColor: Theme.text
                            clip: true
                            echoMode: TextInput.Password
                            focus: true

                            Keys.onReturnPressed: (event) => {
                                root.submitPassword(); event.accepted = true
                            }
                            Keys.onEnterPressed: (event) => {
                                root.submitPassword(); event.accepted = true
                            }
                            Keys.onEscapePressed: (event) => {
                                root.passwordMode = false
                                root.pendingSsid = ""
                                Qt.callLater(() => search.forceActiveFocus())
                                event.accepted = true
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredWidth: 90
                            Layout.preferredHeight: 32
                            radius: 16
                            color: cancelHover.hovered
                                   ? Theme.alpha(Theme.text, 0.12)
                                   : Theme.alpha(Theme.text, 0.06)

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Theme.text
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.fontXs
                            }

                            HoverHandler { id: cancelHover }
                            TapHandler {
                                onTapped: {
                                    root.passwordMode = false
                                    root.pendingSsid = ""
                                    Qt.callLater(() => search.forceActiveFocus())
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 90
                            Layout.preferredHeight: 32
                            radius: 16
                            color: connectHover.hovered
                                   ? Theme.alpha(Theme.blue, 0.32)
                                   : Theme.alpha(Theme.blue, 0.22)

                            Text {
                                anchors.centerIn: parent
                                text: "Connect"
                                color: Theme.text
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.fontXs
                            }

                            HoverHandler { id: connectHover }
                            TapHandler { onTapped: root.submitPassword() }
                        }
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
                    visible: !root.passwordMode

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
                                WifiNetworks.filter = text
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
                        text: "Filter Networks..."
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
                    model: WifiNetworks.filtered
                    boundsBehavior: Flickable.StopAtBounds
                    visible: !root.passwordMode

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property string sec: modelData.security || "OPEN"
                        readonly property bool secured: sec !== "OPEN" && sec !== ""

                        width: listView.width
                        height: 44
                        radius: 8
                        color: isSelected
                               ? Theme.alpha(Theme.blue, 0.18)
                               : (modelData.inUse
                                  ? Theme.alpha(Theme.green, 0.12)
                                  : (hover.hovered
                                     ? Theme.alpha(Theme.text, 0.06)
                                     : "transparent"))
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
                                color: modelData.inUse
                                       ? Theme.alpha(Theme.green, 0.28)
                                       : Theme.alpha(Theme.text, 0.08)

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf1eb"
                                    color: modelData.inUse
                                           ? Theme.green
                                           : Theme.alpha(Theme.text, 0.7)
                                    font.family: Theme.nerdFont
                                    font.pixelSize: 14
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.ssid
                                        color: isSelected
                                               ? Theme.text
                                               : Theme.alpha(Theme.text, 0.9)
                                        font.family: "Noto Sans"
                                        font.pixelSize: 12
                                        font.weight: modelData.inUse
                                                     ? Font.DemiBold
                                                     : Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "\uf023"
                                        color: Theme.alpha(Theme.text, 0.4)
                                        font.family: Theme.nerdFont
                                        font.pixelSize: 10
                                        visible: secured
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.signal + "% · "
                                          + (modelData.inUse
                                             ? "Connected"
                                             : (secured ? "Protegida" : "Aberta"))
                                    color: modelData.inUse
                                           ? Theme.green
                                           : Theme.alpha(Theme.text, 0.4)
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
                        visible: WifiNetworks.filtered.length === 0
                        text: WifiNetworks.loading
                              ? "Carregando..."
                              : "No visible networks"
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
                    visible: !root.passwordMode
                }
            }
        }
    }
}