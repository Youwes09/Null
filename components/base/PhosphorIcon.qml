import QtQuick

Text {
    property string icon: ""
    property int    size: 20
    property color  clr:  Qt.rgba(1, 1, 1, 0.6)

    text:           icon
    font.family:    "Phosphor-Light"
    font.pixelSize: size
    color:          clr
}
