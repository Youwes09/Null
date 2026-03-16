import QtQuick

Item {
    id: root
    property var widgets: []

    readonly property int   cols:  12
    readonly property int   rows:  6
    readonly property real  gap:   14
    readonly property real  pad:   14
    readonly property real  cellW: (width  - pad * 2 - gap * (cols - 1)) / cols
    readonly property real  cellH: (height - pad * 2 - gap * (rows - 1)) / rows

    Repeater {
        model: root.widgets.length

        delegate: Item {
            property var w: root.widgets[index]

            x: root.pad + w.col * (root.cellW + root.gap)
            y: root.pad + w.row * (root.cellH + root.gap)

            width:  w.cols * root.cellW + (w.cols - 1) * root.gap
            height: w.rows * root.cellH + (w.rows - 1) * root.gap

            Rectangle {
                id: tile
                anchors.fill: parent
                radius:       18
                color:        Qt.rgba(1, 1, 1, 0.03)
                clip:         true

                // Top hairline
                Rectangle {
                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    height: 1
                    color:  Qt.rgba(1, 1, 1, 0.18)
                }

                // Left hairline
                Rectangle {
                    anchors { top: parent.top; left: parent.left; bottom: parent.bottom }
                    width: 1
                    color: Qt.rgba(1, 1, 1, 0.08)
                }

                // Bottom dark edge
                Rectangle {
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    height: 1
                    color:  Qt.rgba(0, 0, 0, 0.20)
                }

                // Inner glow
                Rectangle {
                    anchors.fill: parent
                    radius:       parent.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.035) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.000) }
                    }
                }

                Loader {
                    id:           loader
                    anchors.fill: parent
                    source:       "../../widgets/" + w.widgetType + "/" +
                                  capitalize(w.widgetType) + ".qml"
                    onStatusChanged: {
                        if (status === Loader.Error)
                            console.warn("Widget failed:", w.widgetType)
                    }
                }

                Text {
                    anchors.centerIn:   parent
                    text:               w.widgetType.toUpperCase()
                    color:              Qt.rgba(1, 1, 1, 0.07)
                    font.pixelSize:     10
                    font.family:        "Inter"
                    font.letterSpacing: 3
                    font.weight:        Font.Medium
                    visible:            loader.status !== Loader.Ready
                }
            }

            Rectangle {
                anchors.fill: parent
                radius:       tile.radius
                color:        "transparent"
                border.color: Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
            }
        }
    }

    function capitalize(s) {
        return s.charAt(0).toUpperCase() + s.slice(1)
    }
}
