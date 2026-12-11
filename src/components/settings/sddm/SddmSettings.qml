import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Item {
    id: root

    readonly property string activeName: SddmService.activeTheme !== null ? SddmService.activeTheme.name : (SddmService.effective.current.length > 0 ? SddmService.effective.current : "padrão do SDDM")

    function moveSelection(dx, dy) {
        if (SddmService.enabled)
            themeGrid.moveSelection(dx, dy);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "Tela de login"
                    color: Theme.text
                    font.family: Theme.bodyFont
                    font.pixelSize: Math.round(Theme.fontXl * 1.3)
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: SddmService.enabled ? "Tema ativo: " + root.activeName + (SddmService.effective.currentSource.length > 0 ? " · " + SddmService.effective.currentSource : "") : "SDDM não detectado neste sistema"
                    color: Theme.alpha(Theme.text, 0.45)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    elide: Text.ElideMiddle
                }
            }

            Text {
                visible: SddmService.enabled
                text: "Setas navegam"
                color: Theme.alpha(Theme.text, 0.3)
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontSm
            }

            ActionButton {
                Layout.preferredWidth: 170
                label: SddmService.scanning ? "Lendo..." : "Recarregar"
                glyph: Theme.glyphRefresh
                enabled: SddmService.enabled && !SddmService.scanning && !SddmService.busy
                onClicked: SddmService.refresh()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.alpha(Theme.text, 0.07)
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: helperColumn.implicitHeight + 28
            visible: SddmService.enabled && !SddmService.helperAvailable
            radius: 10
            color: Theme.alpha(Theme.yellow, 0.1)
            border.width: 1
            border.color: Theme.alpha(Theme.yellow, 0.3)

            RowLayout {
                id: helperColumn

                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: Theme.glyphWarning
                    color: Theme.yellow
                    font.family: Theme.nerdFont
                    font.pixelSize: Theme.fontLg
                }

                Text {
                    Layout.fillWidth: true
                    text: "Helper privilegiado ausente. Aplicar, instalar e remover exigem /usr/bin/paraelio-sddm-helper e a política Polkit — consulte docs/sddm.md."
                    color: Theme.alpha(Theme.text, 0.75)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    wrapMode: Text.WordWrap
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: conflictColumn.implicitHeight + 28
            visible: SddmService.conflicts.length > 0 || SddmService.externalOverrides.length > 0
            radius: 10
            color: Theme.alpha(Theme.red, 0.1)
            border.width: 1
            border.color: Theme.alpha(Theme.red, 0.3)

            ColumnLayout {
                id: conflictColumn

                anchors.fill: parent
                anchors.margins: 14
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: SddmService.conflicts.length > 0 ? "Outro arquivo de configuração do SDDM tem precedência" : "Arquivos do SDDM com precedência sobre o shell"
                    color: Theme.red
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: SddmService.conflicts

                    Text {
                        required property var modelData

                        Layout.fillWidth: true
                        text: "• " + modelData.key + ": valor efetivo \"" + modelData.effectiveValue + "\" definido em " + (modelData.winner.length > 0 ? modelData.winner : "outro arquivo") + " (o shell gravou \"" + modelData.managedValue + "\")"
                        color: Theme.alpha(Theme.text, 0.7)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontSm
                        wrapMode: Text.WordWrap
                    }
                }

                Repeater {
                    model: SddmService.externalOverrides

                    Text {
                        required property var modelData

                        Layout.fillWidth: true
                        text: "• " + modelData.path + " define " + modelData.key + "=\"" + modelData.value + "\""
                        color: Theme.alpha(Theme.text, 0.7)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontSm
                        wrapMode: Text.WrapAnywhere
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "O shell não altera arquivos de outros pacotes. Ajuste o arquivo indicado antes de aplicar um tema."
                    color: Theme.alpha(Theme.text, 0.45)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    wrapMode: Text.WordWrap
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: messageColumn.implicitHeight + 28
            visible: SddmService.lastError.length > 0 || SddmService.previewError.length > 0
            radius: 10
            color: Theme.alpha(Theme.red, 0.08)
            border.width: 1
            border.color: Theme.alpha(Theme.red, 0.25)

            ColumnLayout {
                id: messageColumn

                anchors.fill: parent
                anchors.margins: 14
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: SddmService.lastError.length > 0 ? SddmService.lastError : SddmService.previewError
                    color: Theme.red
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontMd
                    wrapMode: Text.WordWrap
                }

                Repeater {
                    model: SddmService.lastErrorDetails

                    Text {
                        required property string modelData

                        Layout.fillWidth: true
                        text: "• " + modelData
                        color: Theme.alpha(Theme.text, 0.55)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontSm
                        wrapMode: Text.WrapAnywhere
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: SddmService.previewError.length > 0 && SddmService.previewRunning
                    text: "Dica: a prévia abre o greeter real em modo de teste; feche a janela do greeter para encerrá-la."
                    color: Theme.alpha(Theme.text, 0.4)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    wrapMode: Text.WordWrap
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: successText.implicitHeight + 24
            visible: SddmService.lastMessage.length > 0
            radius: 10
            color: Theme.alpha(Theme.green, 0.1)
            border.width: 1
            border.color: Theme.alpha(Theme.green, 0.25)

            Text {
                id: successText

                anchors.fill: parent
                anchors.margins: 12
                text: SddmService.lastMessage
                color: Theme.green
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontSm
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !SddmService.enabled
            spacing: 10

            Item {
                Layout.fillHeight: true
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Theme.glyphMonitor
                color: Theme.alpha(Theme.text, 0.2)
                font.family: Theme.nerdFont
                font.pixelSize: Math.round(Theme.fontXl * 2)
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "SDDM não encontrado"
                color: Theme.text
                font.family: Theme.bodyFont
                font.pixelSize: Math.round(Theme.fontXl * 1.05)
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                Layout.maximumWidth: 520
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: "A tela de login só pode ser gerenciada quando o SDDM está instalado. O restante do Paraelio Shell funciona normalmente. Defina \"sddm\": { \"enabled\": true } para exibir esta seção mesmo assim."
                color: Theme.alpha(Theme.text, 0.45)
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontMd
                wrapMode: Text.WordWrap
            }

            Item {
                Layout.fillHeight: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: SddmService.enabled
            spacing: 22

            ThemeGrid {
                id: themeGrid

                Layout.fillWidth: true
                Layout.fillHeight: true
                themes: SddmService.themes
                selectedId: SddmService.selectedId
                busy: SddmService.busy
                onSelected: id => SddmService.select(id)
            }

            ThemeDetails {
                Layout.preferredWidth: 400
                Layout.fillHeight: true
                theme: SddmService.selectedTheme
            }
        }
    }
}
