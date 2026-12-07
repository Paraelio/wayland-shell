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

    property string query: ""
    property var results: []
    property int selectedIndex: 0

    // Modos de operação
    readonly property bool calcMode: query.length > 0 && query.charAt(0) === "="
    readonly property bool fileMode: query.length > 0 && (query.startsWith("/") || query.startsWith("~") || query.startsWith("file://"))
    readonly property bool scriptMode: query.length > 0 && query.charAt(0) === ">"
    
    readonly property string calcExpression: calcMode ? query.substring(1).trim() : ""
    readonly property string scriptCmd: scriptMode ? query.substring(1).trim() : ""

    property string calcResult: ""
    property string calcError: ""

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-launcher"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.Exclusive
                                : WlrKeyboardFocus.None

    visible: opened

    readonly property int listHeight: {
        if (calcMode) return (calcExpression.length > 0 ? 56 : 0)
        if (fileMode) return Math.min(FileSearch.results.length * 50, 460)
        return Math.min(root.results.length * 50, 460)
    }
    readonly property int cardHeight: Math.min(560, 86 + listHeight)

    onOpenedChanged: {
        if (opened) {
            ShellHistory.load()
            query = ""
            results = Apps.search("")
            FileSearch.results = []
            selectedIndex = 0
            calcResult = ""
            calcError = ""
            input.text = ""
            resultsList.positionViewAtIndex(0, ListView.Beginning)
            Qt.callLater(() => input.forceActiveFocus())
        }
    }

    onQueryChanged: {
        if (calcMode) {
            results = []
            FileSearch.results = []
            calcResult = ""
            calcError = ""
            selectedIndex = -1
            if (calcExpression.length > 0) calcDebounce.restart()
            else calcProc.running = false
        } 
        else if (fileMode) {
            results = []
            calcResult = ""
            calcError = ""
            selectedIndex = -1
            fileDebounce.restart()
        } 
        else if (scriptMode) {
            results = ShellHistory.search(scriptCmd)
            calcResult = ""
            calcError = ""
            // Reseta o índice para -1 ao digitar, para que Enter rode o texto digitado
            selectedIndex = -1
        } 
        else {
            calcResult = ""
            calcError = ""
            FileSearch.results = []
            results = Apps.search(query)
            selectedIndex = 0
        }
        resultsList.positionViewAtIndex(0, ListView.Beginning)
    }

    function executeScript(cmd, inTerminal) {
        if (inTerminal) {
            Quickshell.execDetached(["ghostty", "-e", "sh", "-c", cmd + "; exec zsh"])
        } else {
            bgRunner._cmdName = cmd
            bgRunner.command = ["sh", "-c", cmd + " 2>&1"]
            bgRunner.running = true
        }
        root.closeRequested()
    }

    function launch(index, inTerminal = false) {
        if (calcMode) {
            if (calcResult.length > 0) {
                Quickshell.execDetached(["wl-copy", calcResult])
                root.closeRequested()
            }
            return
        }
        
        if (fileMode) {
            if (index >= 0 && index < FileSearch.results.length) {
                Quickshell.execDetached(["xdg-open", FileSearch.results[index].path])
                root.closeRequested()
            }
            return
        }

        if (scriptMode) {
            // Se o index for -1 (nada selecionado na lista), executa o texto digitado
            const cmd = (index >= 0 && index < results.length) ? results[index] : scriptCmd
            if (cmd.length > 0) {
                executeScript(cmd, inTerminal)
            }
            return
        }
        
        if (index < 0 || index >= results.length) return
        const app = results[index]
        try {
            app.execute()
        } catch (e) {
            console.warn("[launcher] execute failed:", e)
        }
        root.closeRequested()
    }

    function moveSelection(delta) {
        if (calcMode) return

        if (scriptMode) {
            let newIndex = selectedIndex + delta
            // Se for menor que -1, trava em -1 (modo "digitar comando")
            if (newIndex < -1) newIndex = -1
            // Se passar do fim, trava no último
            if (newIndex >= results.length) newIndex = results.length - 1
            
            selectedIndex = newIndex
            
            if (selectedIndex >= 0) {
                resultsList.positionViewAtIndex(selectedIndex, ListView.Contain)
            }
            return
        }

        // Lógica normal para apps e arquivos
        let total = fileMode ? FileSearch.results.length : results.length
        if (total === 0) return
        selectedIndex = Math.max(0, Math.min(total - 1, selectedIndex + delta))
        resultsList.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    Timer {
        id: calcDebounce
        interval: 150
        onTriggered: {
            if (root.calcExpression.length > 0) {
                if (calcProc.running) calcProc.running = false
                calcProc.command = ["kalker", root.calcExpression]
                calcProc.running = true
            }
        }
    }

    Timer {
        id: fileDebounce
        interval: 100
        onTriggered: FileSearch.search(root.query)
    }

    Process {
        id: calcProc
        running: false
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                let out = text.trim()
                if (out.startsWith("= ")) out = out.substring(2)
                else if (out.startsWith("=")) out = out.substring(1)
                
                if (out.length > 0) {
                    root.calcResult = out
                    root.calcError = ""
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const err = text.trim()
                if (err.length > 0) {
                    root.calcError = err.split("\n")[0]
                }
            }
        }
    }

    Process {
        id: bgRunner
        running: false
        property string _cmdName: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let out = text.trim()
                if (out.length > 200) out = out.substring(0, 197) + "..."
                const title = "Comando: " + bgRunner._cmdName
                const body = out.length > 0 ? out : "Executado com sucesso (sem saída)."
                Quickshell.execDetached(["notify-send", "-a", "Launcher", title, body])
            }
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
                topMargin: 120
            }
            width: 520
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

                Rectangle {
                    id: inputRow
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    Layout.minimumHeight: 44
                    Layout.maximumHeight: 44
                    radius: 10
                    color: Theme.alpha(Theme.text, 0.05)
                    border.width: 1
                    border.color: input.activeFocus
                                  ? Theme.alpha(Theme.blue, 0.55)
                                  : Theme.alpha(Theme.text, 0.1)

                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        Text {
                            text: root.calcMode ? "󰃬" : (root.fileMode ? "󰈔" : (root.scriptMode ? "󰆍" : "\uf002"))
                            color: root.calcMode
                                   ? Theme.alpha(Theme.green, 0.9)
                                   : (root.fileMode ? Theme.alpha(Theme.yellow, 0.9) 
                                   : (root.scriptMode ? Theme.alpha(Theme.red, 0.9) : Theme.alpha(Theme.text, 0.5)))
                            font.family: Theme.nerdFont
                            font.pixelSize: 15
                        }

                        TextInput {
                            id: input
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 15
                            selectionColor: Theme.alpha(Theme.blue, 0.4)
                            selectedTextColor: Theme.text
                            clip: true
                            focus: true
                            activeFocusOnTab: true

                            onTextChanged: root.query = text

                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: (event) => {
                                switch (event.key) {
                                    case Qt.Key_Up:
                                        root.moveSelection(-1)
                                        event.accepted = true
                                        break
                                    case Qt.Key_Down:
                                        root.moveSelection(1)
                                        event.accepted = true
                                        break
                                    case Qt.Key_PageUp:
                                        root.moveSelection(-5)
                                        event.accepted = true
                                        break
                                    case Qt.Key_PageDown:
                                        root.moveSelection(5)
                                        event.accepted = true
                                        break
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        const shift = (event.modifiers & Qt.ShiftModifier) !== 0
                                        root.launch(root.selectedIndex, shift)
                                        event.accepted = true
                                        break
                                    case Qt.Key_Escape:
                                        root.closeRequested()
                                        event.accepted = true
                                        break
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 20
                            radius: 4
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.alpha(Theme.text, 0.15)
                            visible: input.text.length === 0

                            Text {
                                anchors.centerIn: parent
                                text: "ESC"
                                color: Theme.alpha(Theme.text, 0.35)
                                font.family: "Noto Sans"
                                font.pixelSize: 9
                                font.weight: Font.Medium
                            }
                        }
                    }

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: 42
                            verticalCenter: parent.verticalCenter
                        }
                        text: root.calcMode
                              ? "Expression (e.g.: 2+2, sin(pi/4), 5! )"
                              : (root.fileMode 
                                 ? "Search files (e.g.: ~/Downloads, /etc)" 
                                 : (root.scriptMode 
                                    ? "Run command (↓ selects history | Shift+Enter: terminal)" 
                                    : "Search applications..."))
                        color: Theme.alpha(Theme.text, 0.35)
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                        visible: input.text.length === 0
                    }
                }

                ListView {
                    id: resultsList
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.calcMode ? 0 : root.listHeight
                    Layout.minimumHeight: 0
                    visible: !root.calcMode
                    clip: true
                    spacing: 2
                    model: root.fileMode ? FileSearch.results : root.results
                    boundsBehavior: Flickable.StopAtBounds
                   
                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        // Se selectedIndex for -1, nenhum item fica com destaque visual
                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property bool isFile: root.fileMode
                        readonly property bool isScript: root.scriptMode
                        
                        readonly property string title: isFile || isScript ? modelData : (modelData.name || modelData)
                        readonly property string subtitle: isFile ? modelData.path : (isScript ? "Pressione Enter para executar" : (modelData.comment || modelData.genericName || ""))
                        
                        readonly property string resolvedIcon: {
                            if (isScript) return Quickshell.iconPath("utilities-terminal", true)
                            if (isFile) return Quickshell.iconPath("text-x-generic", true)
                            
                            const icon = modelData.icon
                            if (!icon) return ""
                            if (icon.startsWith("/")) return "file://" + icon
                            if (icon.startsWith("file://") || icon.startsWith("image://") || icon.startsWith("qrc:"))
                                return icon
                            const p = Quickshell.iconPath(icon, false)
                            return (p && p.length > 0) ? p : ""
                        }

                        width: resultsList.width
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
                            spacing: 12

                            Item {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 6
                                    color: Theme.alpha(isFile ? Theme.yellow : (isScript ? Theme.red : Theme.blue), 0.2)
                                    z: 0

                                    Text {
                                        anchors.centerIn: parent
                                        text: (title || "?").charAt(0).toUpperCase()
                                        color: Theme.text
                                        font.family: "Noto Sans"
                                        font.pixelSize: 14
                                        font.weight: Font.Bold
                                    }
                                }

                                Image {
                                    anchors.fill: parent
                                    source: resolvedIcon
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    visible: status === Image.Ready
                                    z: 1
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: title
                                    color: isSelected ? Theme.text : Theme.alpha(Theme.text, 0.9)
                                    font.family: isScript ? "FiraCode Nerd Font" : "Noto Sans"
                                    font.pixelSize: 13
                                    font.weight: isSelected ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: subtitle
                                    color: Theme.alpha(Theme.text, 0.45)
                                    font.family: "Noto Sans"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    visible: text.length > 0
                                }
                            }
                        }

                        HoverHandler {
                            id: hover
                            onHoveredChanged: {
                                if (hovered) root.selectedIndex = index
                            }
                        }

                        TapHandler {
                            onTapped: {
                                root.selectedIndex = index
                                root.launch(index, false)
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: (root.fileMode ? FileSearch.results.length : root.results.length) === 0
                        text: root.query.length > 0
                              ? "No results for \"" + root.query + "\""
                              : "Type to search..."
                        color: Theme.alpha(Theme.text, 0.4)
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    visible: root.calcMode && root.calcExpression.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 10
                    color: root.calcError.length > 0 ? Theme.alpha(Theme.red, 0.12) : Theme.alpha(Theme.green, 0.12)
                    border.width: 1
                    border.color: root.calcError.length > 0 ? Theme.alpha(Theme.red, 0.4) : Theme.alpha(Theme.green, 0.4)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: root.calcError.length > 0 ? "󰅚" : "="
                            color: root.calcError.length > 0 ? Theme.red : Theme.green
                            font.family: Theme.nerdFont
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: root.calcError.length > 0 ? root.calcError : (root.calcResult.length > 0 ? root.calcResult : "Calculating...")
                            color: root.calcError.length > 0 ? Theme.red : Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: root.calcResult.length > 0 && root.calcError.length === 0
                            text: "Enter to copy"
                            color: Theme.alpha(Theme.text, 0.35)
                            font.family: "Noto Sans"
                            font.pixelSize: 10
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.launch(0)
                    }
                }
                
                Text {
                    visible: root.calcMode && root.calcExpression.length === 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "Type an expression after ="
                    color: Theme.alpha(Theme.text, 0.35)
                    font.family: "Noto Sans"
                    font.pixelSize: 12
                }
            }
        }
    }
}