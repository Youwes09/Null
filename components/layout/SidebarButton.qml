import QtQuick

Rectangle {
    id: root

    property bool active: false
    signal clicked()

    width:  34
    height: 34
    radius: active ? 17 : 8

    color: active
        ? Qt.rgba(0.49, 0.62, 0.49, 0.22)
        : hovered ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)

    border.color: active ? "#7d9e7d" : Qt.rgba(1, 1, 1, 0.0)
    border.width: 1

    property bool hovered: false

    Behavior on color { ColorAnimation { duration: 180 } }
    Behavior on radius { NumberAnimation { duration: 180 } }

    MouseArea {
        anchors.fill:        parent
        hoverEnabled:        true
        onEntered:           root.hovered = true
        onExited:            root.hovered = false
        onClicked:           root.clicked()
        cursorShape:         Qt.PointingHandCursor
    }
}
