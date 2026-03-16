import QtQuick

Item {
    id: cardRoot
    property string widgetType:    ""
    property int    instanceIndex: -1   // passed through to widgets that need it (e.g. ProjectCard)

    Rectangle {
        id:           bg
        anchors.fill: parent
        radius:       16
        color:        Qt.rgba(1, 1, 1, 0.07)
        border.color: Qt.rgba(1, 1, 1, 0.09)
        border.width: 1

        Loader {
            id:           loader
            anchors.fill: parent
            asynchronous: true

            // Use setSource so we can pass instanceIndex as an initial property
            Component.onCompleted: {
                var props = {}
                if (cardRoot.instanceIndex >= 0)
                    props["instanceIndex"] = cardRoot.instanceIndex
                setSource(
                    "../../widgets/" + cardRoot.widgetType + "/" + cardRoot.widgetType + ".qml",
                    props
                )
            }

            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn("Widget failed:", cardRoot.widgetType)
            }
        }

        Text {
            anchors.centerIn:    parent
            text:                cardRoot.widgetType
            color:               Qt.rgba(1, 1, 1, 0.15)
            font.pixelSize:      11
            font.letterSpacing:  2
            font.capitalization: Font.AllUppercase
            visible:             loader.status !== Loader.Ready
        }
    }
}
