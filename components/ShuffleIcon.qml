import QtQuick
import QtQuick.Shapes

// Ícone de shuffle monocromático (path do Material Icons), para acompanhar
// a cor de destaque sem depender do emoji colorido do sistema.
Item {
    id: root

    property color color: "#ffffff"

    implicitWidth: 24
    implicitHeight: 24

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            PathSvg {
                path: "M10.59 9.17L5.41 4 4 5.41l5.17 5.17 1.42-1.41zM14.5 4l2.04 2.04L4 18.59 5.41 20 17.96 7.46 20 9.5V4h-5.5zm.33 9.41l-1.41 1.41 3.13 3.13L14.5 20H20v-5.5l-2.04 2.04-3.13-3.13z"
            }
        }
    }
}
