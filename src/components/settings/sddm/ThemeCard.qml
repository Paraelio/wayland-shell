import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../../services"

Item {
    id: root

    property var themeData: null
    property bool selected: false

    signal activated

    readonly property var candidates: themeData !== null && themeData.screenshotCandidates ? themeData.screenshotCandidates : []
    readonly property string themePath: themeData !== null ? themeData.path : ""
    readonly property string currentId: SddmService.effective.current
    readonly property bool isActive: themeData !== null && themeData.id === currentId
    readonly property string sourceLabel: themeData !== null && themeData.source === "system" ? "Sistema" : "Pessoal"
    readonly property string sourceGlyph: themeData !== null && themeData.source === "system" ? Theme.glyphSystem : Theme.glyphUser
    readonly property int warningCount: themeData !== null && themeData.warnings ? themeData.warnings.length : 0

    property int candidateIndex: 0
    property bool previewFailed: false

    onThemePathChanged: {
        candidateIndex = 0;
        previewFailed = false;
    }
    onCandidatesChanged: {
        candidateIndex = 0;
        previewFailed = false;
    }

    readonly property string previewSource: {
        if (previewFailed || candidates.length === 0 || candidateIndex >= candidates.length)
            return "";

        return "file://" + themePath + "/" + candidates[candidateIndex];
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: root.selected ? Theme.alpha(Theme.blue, 0.14) : (hover.hovered ? Theme.alpha(Theme.text, 0.08) : Theme.alpha(Theme.text, 0.04))
        border.width: 1
        border.color: root.selected ? Theme.alpha(Theme.blue, 0.65) : Theme.alpha(Theme.text, 0.08)

        Behavior on color {
            ColorAnimation {
                duration: 90
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        ClippingRectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round((root.width - 28) * 9 / 16)
            radius: 10
            color: Theme.mantle

            Image {
                anchors.fill: parent
                source: root.previewSource
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 480
                sourceSize.height: 270
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 100
                    }
                }

                onStatusChanged: {
                    if (status !== Image.Error)
                        return;

                    if (root.candidateIndex + 1 < root.candidates.length)
                        root.candidateIndex += 1;
                    else
                        root.previewFailed = true;
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: root.previewSource.length === 0
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Theme.glyphImage
                    color: Theme.alpha(Theme.text, 0.28)
                    font.family: Theme.nerdFont
                    font.pixelSize: Math.round(Theme.fontXl * 1.8)
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Sem prévia"
                    color: Theme.alpha(Theme.text, 0.4)
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontMd
                }
            }

            Rectangle {
                visible: root.isActive
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 10
                height: 32
                width: activeLabel.implicitWidth + 26
                radius: 16
                color: Theme.alpha(Theme.blue, 0.9)

                Text {
                    id: activeLabel
                    anchors.centerIn: parent
                    text: "Ativo"
                    color: Theme.crust
                    font.family: Theme.bodyFont
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                visible: root.warningCount > 0
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                width: 32
                height: 32
                radius: 16
                color: Theme.alpha(Theme.yellow, 0.9)

                Text {
                    anchors.centerIn: parent
                    text: Theme.glyphWarning
                    color: Theme.crust
                    font.family: Theme.nerdFont
                    font.pixelSize: Theme.fontMd
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: root.themeData !== null ? root.themeData.name : ""
                color: Theme.text
                font.family: Theme.bodyFont
                font.pixelSize: Theme.fontLg
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                text: root.sourceGlyph
                color: Theme.alpha(Theme.text, 0.45)
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }
        }

        Text {
            Layout.fillWidth: true
            text: {
                if (root.themeData === null)
                    return "";

                const parts = [root.sourceLabel];
                if (root.themeData.version)
                    parts.push("v" + root.themeData.version);
                if (!root.themeData.valid)
                    parts.push("inválido");
                return parts.join(" · ");
            }
            color: root.themeData !== null && !root.themeData.valid ? Theme.red : Theme.alpha(Theme.text, 0.45)
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontSm
            elide: Text.ElideRight
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.activated()
    }
}
