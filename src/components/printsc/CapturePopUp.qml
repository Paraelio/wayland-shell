import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick.Effects
import "../../services"

Item {
    id: root

    PanelWindow {
        anchors { top: true; left: true; right: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "paraelio-shell-capture-ui"
        WlrLayershell.keyboardFocus: (CaptureService.popupOpen && !CaptureService.isRecording) 
                                     ? WlrKeyboardFocus.Exclusive 
                                     : WlrKeyboardFocus.None

        visible: CaptureService.popupOpen && !CaptureService.isRecording

        Item {
            anchors.fill: parent
            focus: visible

            Keys.onEscapePressed: CaptureService.popupOpen = false

            MouseArea {
                anchors.fill: parent
                onClicked: CaptureService.popupOpen = false
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.04, 0.04, 0.06, 0.85)
            }

            // Imagem capturada
            Image {
                id: previewImage
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: 40
                    bottomMargin: 120
                }
                source: CaptureService.tempImagePath ? "file://" + CaptureService.tempImagePath : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                visible: CaptureService.popupOpen && status === Image.Ready // Só aparece se carregou com sucesso

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0,0,0,0.8)
                    shadowVerticalOffset: 10
                }
            }

            // Barra de ferramentas inferior
            Rectangle {
                anchors {
                    bottom: parent.bottom
                    bottomMargin: 40
                    horizontalCenter: parent.horizontalCenter
                }
                width: contentRow.implicitWidth + 24
                height: 52
                radius: 12
                color: Qt.rgba(0.04, 0.04, 0.06, 0.85)
                border.width: 1
                border.color: Theme.alpha(Theme.text, 0.15)

                RowLayout {
                    id: contentRow
                    anchors.centerIn: parent
                    spacing: 12

                    RowLayout {
                        visible: CaptureService.isScreenshotMode
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 110
                            Layout.preferredHeight: 36
                            radius: 8
                            color: copyHover.hovered ? Theme.alpha(Theme.text, 0.1) : "transparent"
                            border.width: 1
                            border.color: Theme.alpha(Theme.text, 0.2)
                            
                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "󰆏"; color: Theme.text; font.family: Theme.nerdFont; font.pixelSize: 14 }
                                Text { text: "Copy"; color: Theme.text; font.family: "Noto Sans"; font.pixelSize: 13; font.weight: Font.Medium }
                            }
                            HoverHandler { id: copyHover }
                            TapHandler { onTapped: CaptureService.copyScreenshot() }
                        }

                        Rectangle {
                            Layout.preferredWidth: 110
                            Layout.preferredHeight: 36
                            radius: 8
                            color: saveHover.hovered ? Theme.alpha(Theme.text, 0.1) : "transparent"
                            border.width: 1
                            border.color: Theme.alpha(Theme.text, 0.2)
                            
                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "󰆓"; color: Theme.text; font.family: Theme.nerdFont; font.pixelSize: 14 }
                                Text { text: "Save"; color: Theme.text; font.family: "Noto Sans"; font.pixelSize: 13; font.weight: Font.Medium }
                            }
                            HoverHandler { id: saveHover }
                            TapHandler { onTapped: CaptureService.saveScreenshot() }
                        }
                    }

                    RowLayout {
                        visible: !CaptureService.isScreenshotMode
                        spacing: 12

                        RowLayout {
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 8
                                color: CaptureService.micEnabled ? Theme.alpha(Theme.text, 0.15) : "transparent"
                                border.width: 1
                                border.color: CaptureService.micEnabled ? Theme.text : Theme.alpha(Theme.text, 0.2)
                                Text { anchors.centerIn: parent; text: "󰍬"; color: CaptureService.micEnabled ? Theme.text : Theme.alpha(Theme.text, 0.5); font.family: Theme.nerdFont; font.pixelSize: 16 }
                                TapHandler { onTapped: CaptureService.micEnabled = !CaptureService.micEnabled }
                            }

                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 8
                                color: CaptureService.sysAudioEnabled ? Theme.alpha(Theme.text, 0.15) : "transparent"
                                border.width: 1
                                border.color: CaptureService.sysAudioEnabled ? Theme.text : Theme.alpha(Theme.text, 0.2)
                                Text { anchors.centerIn: parent; text: "󰕾"; color: CaptureService.sysAudioEnabled ? Theme.text : Theme.alpha(Theme.text, 0.5); font.family: Theme.nerdFont; font.pixelSize: 16 }
                                TapHandler { onTapped: CaptureService.sysAudioEnabled = !CaptureService.sysAudioEnabled }
                            }

                            Rectangle {
                                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 8
                                color: CaptureService.mouseEnabled ? Theme.alpha(Theme.text, 0.15) : "transparent"
                                border.width: 1
                                border.color: CaptureService.mouseEnabled ? Theme.text : Theme.alpha(Theme.text, 0.2)
                                Text { anchors.centerIn: parent; text: "󰳽"; color: CaptureService.mouseEnabled ? Theme.text : Theme.alpha(Theme.text, 0.5); font.family: Theme.nerdFont; font.pixelSize: 16 }
                                TapHandler { onTapped: CaptureService.mouseEnabled = !CaptureService.mouseEnabled }
                            }
                        }

                        Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 24; color: Theme.alpha(Theme.text, 0.15) }

                        Rectangle {
                            Layout.preferredWidth: 110
                            Layout.preferredHeight: 36
                            radius: 8
                            color: recordHover.hovered ? Theme.alpha(Theme.text, 0.1) : "transparent"
                            border.width: 1
                            border.color: Theme.alpha(Theme.text, 0.2)
                            
                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "󰑊"; color: Theme.text; font.family: Theme.nerdFont; font.pixelSize: 14 }
                                Text { text: "Record"; color: Theme.text; font.family: "Noto Sans"; font.pixelSize: 13; font.weight: Font.Medium }
                            }
                            HoverHandler { id: recordHover }
                            TapHandler { onTapped: CaptureService.startRecording() }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        anchors { top: true; left: true; right: true }
        margins.top: 16
        implicitHeight: 48
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "paraelio-shell-capture-recording"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        visible: CaptureService.isRecording

        Item {
            width: 180
            height: 48
            anchors.centerIn: parent

            Rectangle {
                anchors.fill: parent
                radius: 24
                color: Qt.rgba(0.04, 0.04, 0.06, 0.85)
                border.width: 1
                border.color: Theme.alpha(Theme.red, 0.5)

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 0.6
                    shadowColor: Qt.rgba(0,0,0,0.5)
                    shadowVerticalOffset: 4
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 12; Layout.preferredHeight: 12; radius: 6
                        color: Theme.red
                        
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.2; duration: 600 }
                            NumberAnimation { to: 1.0; duration: 600 }
                        }
                    }

                    Text {
                        text: CaptureService.recordTime + "s"
                        color: Theme.text
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 16
                        color: stopHover.hovered ? Theme.red : Theme.alpha(Theme.red, 0.2)
                        
                        Text {
                            anchors.centerIn: parent
                            text: "󰓛"
                            color: stopHover.hovered ? Theme.base : Theme.red
                            font.family: Theme.nerdFont
                            font.pixelSize: 14
                        }
                        
                        HoverHandler { id: stopHover }
                        TapHandler { onTapped: CaptureService.stopRecording() }
                    }
                }
            }
        }
    }
}