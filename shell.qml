import Quickshell
import Quickshell.Wayland
import QtQuick

ShellRoot {
    Window {
        id: root
        
        // Window properties
        width: 2800
        height: 1800
        visible: true
        title: "Dashboard"

        // Background color
        color: "transparent"

        DashboardRoot {
            anchors.fill: parent
        }
    }
}