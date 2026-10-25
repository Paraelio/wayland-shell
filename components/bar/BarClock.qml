import QtQuick
import "../../services"

Item {
    id: root

    property bool showDate: false
    property var now: new Date()

    implicitWidth: labelRow.implicitWidth
    implicitHeight: Math.round(24 * Theme.barScale)

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Row {
        id: labelRow
        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.showDate ? Theme.glyphCalendar : Theme.glyphClock
            color: Theme.clockColor
            font.family: Theme.nerdFont
            font.pixelSize: Theme.fontMd
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.showDate
                  ? Qt.formatDateTime(root.now, "dddd, dd MMMM yyyy")
                  : Qt.formatDateTime(root.now, "HH:mm")
            color: Theme.clockColor
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showDate = !root.showDate
    }
}