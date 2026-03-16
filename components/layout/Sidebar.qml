import QtQuick
import QtQuick.Layouts
import "../../services" as Services

Rectangle {
    id: root

    property string activeLayoutId: ""
    property var    layouts:        []

    signal layoutSelected(string id)

    width:  52
    radius: 14
    color:  Qt.rgba(0.06, 0.08, 0.07, 0.75)
    border.color: Qt.rgba(1, 1, 1, 0.12)
    border.width: 1

    height: layoutCol.implicitHeight + 32

    ColumnLayout {
        id: layoutCol
        anchors { fill: parent; topMargin: 16; bottomMargin: 16; leftMargin: 9; rightMargin: 9 }
        spacing: 4

        Repeater {
            model: root.layouts

            SidebarButton {
                id: btn
                required property var modelData
                // Guard against null modelData during layout transitions
                active: (modelData && modelData.id) ? (root.activeLayoutId === modelData.id) : false
                Layout.alignment: Qt.AlignHCenter
                onClicked: if(modelData) root.layoutSelected(modelData.id)

                Text {
                    anchors.centerIn: parent
                    text:             btn.modelData ? btn.modelData.icon : ""
                    font.family:      "Phosphor-Light"
                    font.pixelSize:   19
                    color:            btn.active ? "#7d9e7d" : Qt.rgba(1, 1, 1, 0.40)

                    Behavior on color {
                        enabled: btn.active
                        ColorAnimation { duration: 180 }
                    }
                }
            }
        }

    }
}