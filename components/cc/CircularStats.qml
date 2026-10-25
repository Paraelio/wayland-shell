import QtQuick
import "../../services"

Item {
    id: root

    property string label: ""
    property int percentage: 0
    property string detail: ""
    property color ringColor: Theme.blue

    readonly property color activeColor: percentage >= 85 ? Theme.red : ringColor

    width: 100
    height: 120
    Canvas {
        id: bgCanvas
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 90
        height: 90

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, width / 2 - 6, 0, Math.PI * 2);
            ctx.lineWidth = 8;
            ctx.strokeStyle = Theme.alpha(Theme.text, 0.1);
            ctx.stroke();
        }
    }

    Canvas {
        id: fgCanvas
        anchors.fill: bgCanvas

        property int _val: root.percentage
        on_ValChanged: requestPaint()

        Component.onCompleted: requestPaint()

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            
            if (root.percentage <= 0) return;

            var startAngle = -Math.PI / 2;
            var endAngle = startAngle + (Math.PI * 2 * (root.percentage / 100));

            ctx.beginPath();
            ctx.arc(width / 2, height / 2, width / 2 - 6, startAngle, endAngle);
            ctx.lineWidth = 8;
            ctx.lineCap = "round";
            ctx.strokeStyle = root.activeColor;
            ctx.stroke();
        }
    }
    Column {
        anchors.centerIn: bgCanvas
        spacing: -2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.percentage + "%"
            color: Theme.text
            font.family: "Noto Sans"
            font.pixelSize: 20
            font.weight: Font.Bold
        }
    }
    Column {
        anchors.top: bgCanvas.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: Theme.alpha(Theme.text, 0.8)
            font.family: "Noto Sans"
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.detail
            color: Theme.alpha(Theme.text, 0.45)
            font.family: "Noto Sans"
            font.pixelSize: 10
        }
    }
}