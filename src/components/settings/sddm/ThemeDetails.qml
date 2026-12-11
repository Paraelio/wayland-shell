import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Rectangle {
    id: root

    property var theme: null
    property bool confirmingRemove: false

    readonly property string themeId: theme !== null ? theme.id : ""
    readonly property bool isActive: theme !== null && themeId === SddmService.effective.current
    readonly property bool isPersonal: theme !== null && theme.source === "personal"
    readonly property bool isValid: theme !== null && theme.valid === true
    readonly property var warnings: theme !== null && theme.warnings ? theme.warnings : []
    readonly property string sourceLabel: isPersonal ? "Tema pessoal" : "Tema do sistema"

    onThemeChanged: confirmingRemove = false

    color: Theme.alpha(Theme.text, 0.03)
    radius: 14
    border.width: 1
    border.color: Theme.alpha(Theme.text, 0.07)
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 14

        Text {
            Layout.fillWidth: true
            text: root.theme !== null ? root.theme.name : "Selecione um tema"
            color: Theme.text
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontXl
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: root.theme !== null
            text: {
                if (root.theme === null)
                    return "";

                const parts = [root.sourceLabel];
                if (root.theme.author)
                    parts.push(root.theme.author);
                if (root.theme.version)
                    parts.push("v" + root.theme.version);
                return parts.join(" · ");
            }
            color: Theme.alpha(Theme.text, 0.5)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontSm
            elide: Text.ElideRight
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            visible: root.isActive
            radius: 6
            color: Theme.alpha(Theme.blue, 0.14)

            Text {
                anchors.centerIn: parent
                text: "Tema ativo na próxima tela de login"
                color: Theme.blue
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            visible: root.theme !== null && !root.isValid
            radius: 6
            color: Theme.alpha(Theme.red, 0.16)

            Text {
                anchors.centerIn: parent
                text: "Este tema não pode ser aplicado"
                color: Theme.red
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
            }
        }

        ActionButton {
            id: applyButton

            Layout.fillWidth: true
            label: root.isActive ? "Tema já aplicado" : "Aplicar tema (Enter)"
            glyph: Theme.glyphCheck
            primary: true
            enabled: root.isValid && !root.isActive && !SddmService.busy && SddmService.helperAvailable
            onClicked: SddmService.applyTheme(root.themeId)

            Shortcut {
                sequences: ["Return", "Enter", "Num+Enter"]
                autoRepeat: false
                enabled: applyButton.visible && applyButton.enabled && !root.confirmingRemove
                onActivated: applyButton.clicked()
            }
        }

        ActionButton {
            id: previewButton

            Layout.fillWidth: true
            label: SddmService.previewRunning ? "Parar prévia (Backspace)" : "Pré-visualizar (Backspace)"
            glyph: SddmService.previewRunning ? Theme.glyphClose : Theme.glyphPlayCircle
            enabled: root.isValid && SddmService.previewAvailable && root.theme !== null
            onClicked: {
                if (SddmService.previewRunning)
                    SddmService.stopPreview();
                else
                    SddmService.previewTheme(root.themeId);
            }

            Shortcut {
                sequence: "Backspace"
                autoRepeat: false
                enabled: previewButton.visible && previewButton.enabled && !root.confirmingRemove
                onActivated: previewButton.clicked()
            }
        }

        ActionButton {
            Layout.fillWidth: true
            visible: root.isPersonal
            label: "Instalar no sistema"
            glyph: Theme.glyphDownload
            enabled: root.isValid && !SddmService.busy && SddmService.helperAvailable
            onClicked: SddmService.installTheme(root.theme !== null ? root.theme.path : "")
        }

        ActionButton {
            Layout.fillWidth: true
            visible: root.theme !== null && !root.isPersonal && !root.isActive
            label: "Remover tema"
            glyph: Theme.glyphTrash
            danger: true
            enabled: !SddmService.busy && SddmService.helperAvailable
            onClicked: root.confirmingRemove = true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.alpha(Theme.text, 0.08)
        }

        Text {
            Layout.fillWidth: true
            visible: root.theme !== null && root.theme.description.length > 0
            text: root.theme !== null ? root.theme.description : ""
            color: Theme.alpha(Theme.text, 0.7)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontMd
            wrapMode: Text.WordWrap
            maximumLineCount: 4
            elide: Text.ElideRight
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: details.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: details

                width: parent.width
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "ID: " + (root.theme !== null ? root.theme.id : "")
                    color: Theme.alpha(Theme.text, 0.45)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    wrapMode: Text.WrapAnywhere
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.theme !== null && root.theme.mainScript.length > 0
                    text: "QML: " + (root.theme !== null ? root.theme.mainScript : "")
                    color: Theme.alpha(Theme.text, 0.45)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    wrapMode: Text.WrapAnywhere
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.theme !== null && root.theme.qtVersion.length > 0
                    text: "Qt: " + (root.theme !== null ? root.theme.qtVersion : "")
                    color: Theme.alpha(Theme.text, 0.45)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                }

                Text {
                    Layout.fillWidth: true
                    text: root.theme !== null ? root.theme.path : ""
                    color: Theme.alpha(Theme.text, 0.3)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontXs
                    wrapMode: Text.WrapAnywhere
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.warnings.length > 0
                    text: "Avisos"
                    color: Theme.yellow
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: root.warnings

                    Text {
                        required property string modelData

                        Layout.fillWidth: true
                        text: "• " + modelData
                        color: Theme.alpha(Theme.yellow, 0.9)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontXs
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Temas QML são código de terceiros executado pelo greeter do SDDM. Aplique apenas temas em que confia."
            color: Theme.alpha(Theme.text, 0.32)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontXs
            wrapMode: Text.WordWrap
        }
    }

    Item {
        anchors.fill: parent
        visible: root.confirmingRemove
        z: 10

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.6)
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 56, 520)
            height: confirmColumn.implicitHeight + 40
            radius: 12
            color: Theme.mantle
            border.width: 1
            border.color: Theme.alpha(Theme.red, 0.4)

            ColumnLayout {
                id: confirmColumn

                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                Text {
                    Layout.fillWidth: true
                    text: "Remover \"" + (root.theme !== null ? root.theme.name : "") + "\"?"
                    color: Theme.text
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.fillWidth: true
                    text: "O tema é apagado de /usr/share/sddm/themes. Temas de pacotes e o tema ativo são recusados pelo helper."
                    color: Theme.alpha(Theme.text, 0.6)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontXs
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ActionButton {
                        Layout.fillWidth: true
                        label: "Cancelar"
                        onClicked: root.confirmingRemove = false
                    }

                    ActionButton {
                        Layout.fillWidth: true
                        label: "Remover"
                        glyph: Theme.glyphTrash
                        danger: true
                        onClicked: {
                            root.confirmingRemove = false;
                            SddmService.removeTheme(root.themeId);
                        }
                    }
                }
            }
        }
    }
}
