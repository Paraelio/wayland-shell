import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"

Item {
    id: root

    property int selectedIndex: 0

    function moveSelection(delta) {
        selectedIndex = Math.max(0, Math.min(1, selectedIndex + delta))
    }

    function activate() {
        if (selectedIndex === 0) {
            EulerService.fetchRandom()
        } else if (selectedIndex === 1 && EulerService.problem) {
            Quickshell.execDetached(["xdg-open", EulerService.problem.link])
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 20

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            radius: 10
            color: root.selectedIndex === 0 ? Theme.alpha(Theme.blue, 0.25) : Theme.alpha(Theme.blue, 0.10)
            border.width: root.selectedIndex === 0 ? 2 : 1
            border.color: root.selectedIndex === 0 ? Theme.blue : Theme.alpha(Theme.blue, 0.3)

            Text {
                anchors.centerIn: parent
                text: "Random Problem 󰑓"
                color: Theme.blue
                font.family: "Noto Sans"
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectedIndex = 0
                    root.activate()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 16
            color: Theme.alpha(Theme.text, 0.05)
            border.width: 1
            border.color: Theme.alpha(Theme.text, 0.1)
            visible: EulerService.problem !== null

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    text: "Problem " + (EulerService.problem?.number || "")
                    color: Theme.yellow
                    font.family: "Noto Sans"
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    text: EulerService.problem?.title || ""
                    color: Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: descText.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Text {
                        id: descText
                        width: parent.width
                        text: EulerService.problem?.description || ""
                        textFormat: Text.RichText
                        color: Theme.alpha(Theme.text, 0.8)
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 8
                    color: root.selectedIndex === 1 ? Theme.green : Theme.alpha(Theme.green, 0.2)
                    border.width: root.selectedIndex === 1 ? 2 : 0
                    border.color: Theme.alpha(Theme.green, 0.5)

                    Text {
                        anchors.centerIn: parent
                        text: "Solve on Project Euler 󰁔"
                        color: root.selectedIndex === 1 ? Theme.base : Theme.green
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.selectedIndex = 1
                            root.activate()
                        }
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: EulerService.problem === null
            text: EulerService.loading ? "Fetching problem..." : "No problem loaded."
            color: Theme.alpha(Theme.text, 0.5)
            font.family: "Noto Sans"
            font.pixelSize: 14
        }
    }
}