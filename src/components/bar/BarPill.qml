import QtQuick
import QtQuick.Effects
import "../../services"

Rectangle {
    id: root

    default property alias content: contentRow.data

    property int hPadding: Theme.pillHPadding
    property int vPadding: Theme.pillVPadding
    property int spacing: Theme.pillSpacing
    property bool island: false

    implicitWidth: contentRow.implicitWidth + hPadding * 2
    implicitHeight: contentRow.implicitHeight + vPadding * 2
    radius: implicitHeight / 2
    color: island ? Theme.group : Theme.pill
    border.width: 1
    border.color: island ? Theme.groupBorder : Theme.pillBorder

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.55
        shadowColor: Qt.rgba(0, 0, 0, 0.5)
        shadowVerticalOffset: 4
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: root.spacing
    }
}