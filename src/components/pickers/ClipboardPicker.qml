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
    WlrLayershell.namespace: "paraelio-shell-clipboard"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.Exclusive
                                : WlrKeyboardFocus.None

    visible: opened

    property int selectedIndex: 0
    readonly property int listHeight: Math.min(Clipboard.filtered.length * 52, 460)
    readonly property int cardHeight: Math.min(620, 130 + listHeight)

    onOpenedChanged: {
        if (opened) {
            Clipboard.filter = ""
            Clipboard.refresh()
            selectedIndex = 0
            search.text = ""
            Qt.callLater(() => search.forceActiveFocus())
        }
    }

    onSelectedIndexChanged: {
        if (selectedIndex >= 0 && selectedIndex < listView.count)
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    function copySelected() {
        const e = Clipboard.filtered[selectedIndex]
        if (!e) return
        Clipboard.copyEntry(e.id)
        root.closeRequested()
    }

    function deleteSelected() {
        const e = Clipboard.filtered[selectedIndex]
        if (!e) return
        Clipboard.deleteEntry(e.id)
        Qt.callLater(() => {
            if (selectedIndex >= Clipboard.filtered.length)
                selectedIndex = Math.max(0, Clipboard.filtered.length - 1)
        })
    }

    function moveSelection(delta) {
        if (Clipboard.filtered.length === 0) return
        selectedIndex = Math.max(0, Math.min(Clipboard.filtered.length - 1,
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
                        text: "Clipboard"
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
                        color: clearHover.hovered
                               ? Theme.alpha(Theme.red, 0.28)
                               : Theme.alpha(Theme.red, 0.18)

                        Text {
                            anchors.centerIn: parent
                            text: "Clear tudo"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.fontXs
                        }

                        HoverHandler { id: clearHover }
                        TapHandler {
                            onTapped: {
                                Clipboard.clearAll()
                                Qt.callLater(() => root.selectedIndex = 0)
                            }
                        }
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
                                Clipboard.filter = text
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
                                        root.copySelected(); event.accepted = true; break
                                    case Qt.Key_Delete:
                                        root.deleteSelected(); event.accepted = true; break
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
                        text: "Filter..."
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
                    model: Clipboard.filtered
                    boundsBehavior: Flickable.StopAtBounds

                                        delegate: Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property string preview:
                            (modelData.preview || "").replace(/\n/g, " ")

                        width: listView.width
                        height: modelData.isImage ? 64 : 48 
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
                                Layout.preferredWidth: 48
                                Layout.preferredHeight: 48
                                radius: 6
                                color: Theme.alpha(Theme.blue, 0.2)
                                clip: true

                                Image {
                                    id: previewImage
                                    anchors.fill: parent
                                    source: modelData.isImage ? "file://" + modelData.previewPath : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    visible: modelData.isImage && status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.isImage ? "\uf03e" : "\uf0c5"
                                    color: Theme.text
                                    font.family: Theme.nerdFont
                                    font.pixelSize: 16
                                    visible: !modelData.isImage || previewImage.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: preview
                                    color: isSelected
                                           ? Theme.text
                                           : Theme.alpha(Theme.text, 0.9)
                                    font.family: "Noto Sans"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: "ID " + modelData.id
                                    color: Theme.alpha(Theme.text, 0.35)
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
                                root.copySelected()
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width * 0.8
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        visible: Clipboard.filtered.length === 0
                        text: !Clipboard.available
                              ? "Clipboard history unavailable. Install cliphist and wl-clipboard."
                              : Clipboard.loading
                                ? "Carregando..."
                                : (Clipboard.filter.length > 0
                                   ? "No results"
                                   : "No items in clipboard")
                        color: Theme.alpha(Theme.text, 0.4)
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Enter to copy · Del to remove · Esc to close"
                    color: Theme.alpha(Theme.text, 0.3)
                    font.family: "Noto Sans"
                    font.pixelSize: 10
                }
            }
        }
    }
}