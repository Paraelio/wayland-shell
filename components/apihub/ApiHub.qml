import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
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
    WlrLayershell.namespace: "quickmuse-apihub"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    visible: opened

    readonly property var categories: [
        {
            name: "Games", icon: "󰊗",
            apis: [
                { name: "Free Games", icon: "󰊗", type: "freegames" }
            ]
        },
        {
            name: "Math", icon: "󰃬",
            apis: [
                { name: "arXiv", icon: "󰈙", type: "arxiv" },
                { name: "Project Euler", icon: "󰃬", type: "euler" }
            ]
        },
        {
            name: "Dev", icon: "󰅩",
            apis: [
                { name: "Coming Soon", icon: "󰔓", type: "none" }
            ]
        }
    ]

    property int currentCategory: 0
    property int currentApi: 0

    function changeCategory(delta) {
        currentCategory = (currentCategory + delta + categories.length) % categories.length
        currentApi = 0
        fetchCurrentApi()
        contentRoot.forceActiveFocus()
    }

    function changeApi(delta) {
        const apis = categories[currentCategory].apis
        currentApi = (currentApi + delta + apis.length) % apis.length
        fetchCurrentApi()
        contentRoot.forceActiveFocus()
    }

    function selectApi(catIndex, apiIndex) {
        currentCategory = catIndex
        currentApi = apiIndex
        fetchCurrentApi()
        contentRoot.forceActiveFocus()
    }

    function fetchCurrentApi() {
        const apiType = categories[currentCategory].apis[currentApi]?.type
        if (apiType === "freegames") FreeGames.fetch()
        else if (apiType === "arxiv") ArxivService.fetch()
        else if (apiType === "euler") EulerService.fetchRandom()
        
        if (tabLoader.item) tabLoader.item.selectedIndex = 0
    }

    onOpenedChanged: {
        if (opened) {
            fetchCurrentApi()
            contentRoot.forceActiveFocus()
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                root.closeRequested()
                event.accepted = true
            } 
            else if (event.key === Qt.Key_Tab) {
                if (event.modifiers & Qt.ShiftModifier) root.changeCategory(-1)
                else root.changeCategory(1)
                event.accepted = true
            }
            else if (event.key === Qt.Key_Left) {
                root.changeApi(-1)
                event.accepted = true
            }
            else if (event.key === Qt.Key_Right) {
                root.changeApi(1)
                event.accepted = true
            }
            else if (event.key === Qt.Key_Up) {
                if (tabLoader.item && tabLoader.item.moveSelection) tabLoader.item.moveSelection(-1)
                event.accepted = true 
            }
            else if (event.key === Qt.Key_Down) {
                if (tabLoader.item && tabLoader.item.moveSelection) tabLoader.item.moveSelection(1)
                event.accepted = true 
            }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (tabLoader.item && tabLoader.item.activate) tabLoader.item.activate()
                event.accepted = true 
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.85, 950)
            height: Math.min(parent.height * 0.85, 750)
            radius: 24
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.7)
                shadowVerticalOffset: 12
            }

            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 16

                // ===== Sidebar (Meta-abas) =====
                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 200
                    radius: 16
                    color: Theme.alpha(Theme.text, 0.03)
                    border.width: 1
                    border.color: Theme.alpha(Theme.text, 0.05)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        Repeater {
                            model: root.categories

                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isActive: root.currentCategory === index

                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: 10
                                color: isActive ? Theme.alpha(Theme.blue, 0.15) : (catHover.hovered ? Theme.alpha(Theme.text, 0.06) : "transparent")
                                border.width: isActive ? 1 : 0
                                border.color: Theme.alpha(Theme.blue, 0.3)

                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 10

                                    Text {
                                        text: modelData.icon
                                        color: isActive ? Theme.blue : Theme.alpha(Theme.text, 0.5)
                                        font.family: Theme.nerdFont
                                        font.pixelSize: 16
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        color: isActive ? Theme.text : Theme.alpha(Theme.text, 0.7)
                                        font.family: "Noto Sans"
                                        font.pixelSize: 14
                                        font.weight: isActive ? Font.DemiBold : Font.Medium
                                    }
                                }

                                HoverHandler { id: catHover }
                                TapHandler {
                                    onTapped: {
                                        if (root.currentCategory !== index) root.selectApi(index, 0)
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            radius: 10
                            color: closeHover.hovered ? Theme.alpha(Theme.red, 0.15) : "transparent"

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                Text {
                                    text: "󰈆"
                                    color: Theme.alpha(Theme.text, 0.6)
                                    font.family: Theme.nerdFont
                                    font.pixelSize: 14
                                }
                                Text {
                                    text: "Close"
                                    color: Theme.alpha(Theme.text, 0.6)
                                    font.family: "Noto Sans"
                                    font.pixelSize: 13
                                }
                            }

                            HoverHandler { id: closeHover }
                            TapHandler { onTapped: root.closeRequested() }
                        }
                    }
                }

                // ===== Área Principal (Header + Conteúdo) =====
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 16

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: root.categories[root.currentCategory].apis

                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool isActive: root.currentApi === index

                                Layout.preferredHeight: 36
                                Layout.preferredWidth: apiTextRow.implicitWidth + 24
                                radius: 10
                                color: isActive ? Theme.alpha(Theme.blue, 0.2) : (apiHover.hovered ? Theme.alpha(Theme.text, 0.05) : "transparent")
                                border.width: 1
                                border.color: isActive ? Theme.alpha(Theme.blue, 0.4) : Theme.alpha(Theme.text, 0.08)

                                RowLayout {
                                    id: apiTextRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    
                                    Text {
                                        text: modelData.icon
                                        color: isActive ? Theme.blue : Theme.alpha(Theme.text, 0.5)
                                        font.family: Theme.nerdFont
                                        font.pixelSize: 14
                                    }
                                    Text {
                                        text: modelData.name
                                        color: isActive ? Theme.text : Theme.alpha(Theme.text, 0.6)
                                        font.family: "Noto Sans"
                                        font.pixelSize: 13
                                        font.weight: isActive ? Font.DemiBold : Font.Medium
                                    }
                                }

                                HoverHandler { id: apiHover }
                                TapHandler {
                                    onTapped: root.selectApi(root.currentCategory, index)
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Loader {
                            id: tabLoader
                            anchors.fill: parent
                            sourceComponent: {
                                const apiType = root.categories[root.currentCategory].apis[root.currentApi]?.type
                                if (apiType === "freegames") return freeGamesComp
                                if (apiType === "arxiv") return arxivComp
                                if (apiType === "euler") return eulerComp
                                return emptyComp
                            }
                        }
                    }
                }
            }
        }
    }

    Component { id: freeGamesComp; FreeGamesWidget {} }
    Component { id: arxivComp; ArxivWidget {} }
    Component { id: eulerComp; EulerWidget {} }
    
    Component { 
        id: emptyComp 
        Item {
            Text {
                anchors.centerIn: parent
                text: "Coming Soon..."
                color: Theme.alpha(Theme.text, 0.3)
                font.family: "Noto Sans"
                font.pixelSize: 18
            }
        }
    }
}