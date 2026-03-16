import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import "components/layout" as UI
import "services" as Services

Item {
    id: root
    anchors.fill: parent

    ShaderEffectSource {
        id: blurredBackground
        sourceItem: root.parent
        anchors.fill: parent
        sourceRect: Qt.rect(panel.x, panel.y, panel.width, panel.height)
        visible: false
    }

    Rectangle {
        id: panel
        width:  parent.width  * 0.868
        height: width * (10.0 / 16.0) * 0.788
        anchors.centerIn: parent
        radius:       28
        color:        Qt.rgba(0.06, 0.08, 0.07, 0.82)
        border.color: Qt.rgba(1, 1, 1, 0.10)
        border.width: 1

        readonly property int   gridCols:      12
        readonly property int   gridRows:      6
        readonly property int   splitCol:      6
        readonly property real  spacing:       20
        readonly property real  pad:           22
        readonly property real  topBarH:       40
        readonly property real  topBarSpacing: 20

        readonly property real availW:  width - pad * 2 - spacing * (gridCols - 1)
        readonly property real unitWL:  (availW * 2 / 5) / splitCol
        readonly property real unitWR:  (availW * 3 / 5) / (gridCols - splitCol)
        readonly property real unitH:   (height - pad * 2 - topBarH - topBarSpacing - spacing * (gridRows - 1)) / gridRows

        function colX(col) {
            if (col <= splitCol)
                return pad + col * (unitWL + spacing)
            var leftEdge = pad + splitCol * (unitWL + spacing)
            return leftEdge + (col - splitCol) * (unitWR + spacing)
        }

        function spanW(col, cols) {
            return colX(col + cols) - colX(col) - spacing
        }

        MouseArea { anchors.fill: parent; onClicked: {} }

        RowLayout {
            id: topBar
            anchors {
                top:         parent.top
                left:        parent.left
                right:       parent.right
                topMargin:   panel.pad
                leftMargin:  panel.pad
                rightMargin: panel.pad
            }
            height:  panel.topBarH
            spacing: 10

            Item {
                Layout.preferredWidth: 220
                Layout.fillHeight:     true
                property bool focused: searchInput.activeFocus
                property bool hovered: false

                Rectangle {
                    anchors.fill: parent; radius: 9
                    color:   parent.focused ? Qt.rgba(1, 1, 1, 0.07)
                           : parent.hovered ? Qt.rgba(1, 1, 1, 0.05)
                           : Qt.rgba(1, 1, 1, 0.03)
                    border.color: parent.focused ? Qt.rgba(0.49, 0.62, 0.49, 0.40)
                                 : Qt.rgba(1, 1, 1, 0.07)
                    border.width: 1
                    Behavior on color {
                        enabled: (parent.parent && parent.parent.hovered) || (parent.parent && parent.parent.focused)
                        ColorAnimation { duration: 160 }
                    }
                    Behavior on border.color {
                        enabled: (parent.parent && parent.parent.hovered) || (parent.parent && parent.parent.focused)
                        ColorAnimation { duration: 160 }
                    }
                }

                Row {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 7

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           "\uE1E0"
                        font.family:    "Phosphor-Light"
                        font.pixelSize: 14
                        color:          searchInput.activeFocus
                                        ? Qt.rgba(0.49, 0.62, 0.49, 0.70)
                                        : Qt.rgba(1, 1, 1, 0.25)
                        Behavior on color {
                            enabled: searchInput.activeFocus
                            ColorAnimation { duration: 160 }
                        }
                    }

                    TextInput {
                        id:                  searchInput
                        anchors.verticalCenter: parent.verticalCenter
                        width:               parent.width - 21 - parent.spacing
                        font.family:         "Inter"
                        font.pixelSize:      13
                        color:               "#e8ede8"
                        selectionColor:      Qt.rgba(0.49, 0.62, 0.49, 0.35)
                        selectedTextColor:   "#e8ede8"

                        Text {
                            anchors.fill:   parent
                            text:           "Search…"
                            font.family:    "Inter"
                            font.pixelSize: 13
                            color:          Qt.rgba(1, 1, 1, 0.20)
                            visible:        !searchInput.activeFocus && searchInput.text === ""
                        }

                        Keys.onEscapePressed: { text = ""; focus = false }
                    }
                }

                MouseArea {
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor
                    onEntered:  parent.hovered = true
                    onExited:   parent.hovered = false
                    onClicked:  searchInput.forceActiveFocus()
                    z:          searchInput.activeFocus ? -1 : 0
                }
            }

            Item { Layout.fillWidth: true }
            Item { Layout.fillWidth: true }
        }

        Item {
            id:             progressGroup
            width:          panel.width * 0.30
            height:         panel.topBarH
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top:    parent.top
            anchors.topMargin: panel.pad
            z: 5

            property var  now:         new Date()
            property real dayFraction: (now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds()) / 86400
            property string dayIcon: {
                var h = now.getHours()
                if (h >= 5  && h < 8)  return "\uE5B6"
                if (h >= 8  && h < 18) return "\uE472"
                if (h >= 18 && h < 21) return "\uE474"
                return "\uE58E"
            }

            Timer {
                interval: 60000; running: true; repeat: true; triggeredOnStart: true
                onTriggered: parent.now = new Date()
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left:           parent.left
                anchors.right:          parent.right
                spacing:                8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text:           progressGroup.dayIcon
                    font.family:    "Phosphor-Light"
                    font.pixelSize: 15
                    color:          Qt.rgba(1, 1, 1, 0.40)
                }

                Item {
                    width:  parent.width - pctText.implicitWidth - 15 - 8 - 8
                    height: 4
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent; radius: 2
                        color: Qt.rgba(1, 1, 1, 0.07)
                    }
                    Rectangle {
                        id:     barFill
                        width:  parent.width * progressGroup.dayFraction
                        height: parent.height; radius: 2
                        color:  "#7d9e7d"
                        Behavior on width { NumberAnimation { duration: 800; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        x:      barFill.width - width / 2
                        y:      (parent.height - height) / 2
                        width:  8; height: 8; radius: 4
                        color:  "#7d9e7d"
                        Behavior on x { NumberAnimation { duration: 800; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    id:                     pctText
                    anchors.verticalCenter: parent.verticalCenter
                    text:                   Math.round(progressGroup.dayFraction * 100) + "%"
                    font.family:            "Inter"
                    font.pixelSize:         11
                    color:                  Qt.rgba(1, 1, 1, 0.22)
                }
            }
        }

        Item {
            id:     powerArea
            height: 34
            width:  powerHover.hovered ? powerInner.implicitWidth + 16 : 34
            anchors.right:      parent.right
            anchors.rightMargin: panel.pad
            anchors.top:        parent.top
            anchors.topMargin:  panel.pad
            z: 10

            property bool confirmingShutdown: false
            property bool confirmingRestart:  false

            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            Rectangle {
                anchors.fill: parent; radius: 9
                color:        powerHover.hovered
                              ? Qt.rgba(0.08, 0.10, 0.09, 0.94)
                              : Qt.rgba(1, 1, 1, 0.03)
                border.color: powerHover.hovered
                              ? Qt.rgba(1, 1, 1, 0.10)
                              : Qt.rgba(1, 1, 1, 0.06)
                border.width: 1
                Behavior on color {
                    enabled: powerHover.hovered
                    ColorAnimation { duration: 200 }
                }
                Behavior on border.color {
                    enabled: powerHover.hovered
                    ColorAnimation { duration: 200 }
                }
            }

            Text {
                anchors.centerIn: parent
                text:             "\uE3DA"
                font.family:      "Phosphor-Light"
                font.pixelSize:   16
                color:            Qt.rgba(1, 1, 1, 0.40)
                visible:          !powerHover.hovered
            }

            Row {
                id:               powerInner
                anchors.centerIn: parent
                spacing:          6
                opacity:          powerHover.hovered ? 1.0 : 0.0
                visible:          opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }

                PowerBtn { icon: "\uE2FA"; onTriggered: lockProc.running = true }
                PowerBtn { icon: "\uE330"; onTriggered: suspendProc.running = true }

                Rectangle {
                    width: 1; height: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(1, 1, 1, 0.10)
                }

                PowerBtn {
                    icon:    "\uE094"
                    danger:  true
                    confirm: powerArea.confirmingRestart
                    onTriggered: {
                        if (powerArea.confirmingRestart) {
                            restartProc.running = true
                        } else {
                            powerArea.confirmingShutdown = false
                            powerArea.confirmingRestart  = true
                        }
                    }
                }
                PowerBtn {
                    icon:    "\uE3DA"
                    danger:  true
                    confirm: powerArea.confirmingShutdown
                    onTriggered: {
                        if (powerArea.confirmingShutdown) {
                            shutdownProc.running = true
                        } else {
                            powerArea.confirmingRestart  = false
                            powerArea.confirmingShutdown = true
                        }
                    }
                }
            }

            HoverHandler {
                id: powerHover
                onHoveredChanged: {
                    if (!hovered) {
                        powerArea.confirmingShutdown = false
                        powerArea.confirmingRestart  = false
                    }
                }
            }
        }

        Rectangle {
            anchors {
                top:         topBar.bottom
                topMargin:   panel.topBarSpacing / 2
                left:        parent.left; right: parent.right
                leftMargin:  panel.pad;  rightMargin: panel.pad
            }
            height: 1; color: Qt.rgba(1, 1, 1, 0.06)
        }

        Repeater {
            model: Services.LayoutStore.activeLayout.widgets
            UI.Card {
                required property var modelData
                widgetType:    modelData.widgetType
                instanceIndex: modelData.instanceIndex !== undefined ? modelData.instanceIndex : -1
                x: panel.colX(modelData.col)
                y: panel.pad + panel.topBarH + panel.topBarSpacing +
                   modelData.row * (panel.unitH + panel.spacing)
                width:  panel.spanW(modelData.col, modelData.cols)
                height: modelData.rows * panel.unitH + (modelData.rows - 1) * panel.spacing
                Behavior on x {
                    enabled: false
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
                Behavior on y {
                    enabled: false
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
                Behavior on width {
                    enabled: false
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    enabled: false
                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                }
            }
        }

        component PowerBtn: Item {
            property string icon:    ""
            property bool   danger:  false
            property bool   confirm: false
            signal triggered()

            id:     powerBtn
            width:  30
            height: 30
            property bool hovered: false

            Rectangle {
                anchors.fill: parent; radius: 7
                color: {
                    if (powerBtn.confirm)                    return Qt.rgba(0.80, 0.20, 0.20, 0.28)
                    if (powerBtn.danger && powerBtn.hovered) return Qt.rgba(0.80, 0.20, 0.20, 0.16)
                    if (powerBtn.hovered)                    return Qt.rgba(1, 1, 1, 0.08)
                    return "transparent"
                }
                Behavior on color {
                    enabled: powerBtn.hovered || powerBtn.confirm
                    ColorAnimation { duration: 140 }
                }
            }

            Text {
                anchors.centerIn: parent
                text:           powerBtn.icon
                font.family:    "Phosphor-Light"
                font.pixelSize: 15
                color:          powerBtn.danger
                                ? Qt.rgba(1, 0.45, 0.45, powerBtn.hovered ? 1.0 : 0.65)
                                : Qt.rgba(1, 1, 1, powerBtn.hovered ? 0.90 : 0.50)
                Behavior on color {
                    enabled: powerBtn.hovered
                    ColorAnimation { duration: 140 }
                }
            }

            MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onEntered: powerBtn.hovered = true; onExited: powerBtn.hovered = false
                onClicked: powerBtn.triggered()
            }
        }
    }

    Process { id: shutdownProc; running: false; command: ["systemctl", "poweroff"] }
    Process { id: restartProc;  running: false; command: ["systemctl", "reboot"] }
    Process { id: suspendProc;  running: false; command: ["systemctl", "suspend"] }
    Process { id: lockProc;     running: false; command: ["loginctl", "lock-session"] }

    UI.Sidebar {
        anchors { verticalCenter: panel.verticalCenter; right: panel.left; rightMargin: 12 }
        layouts:          Services.LayoutStore.layouts
        activeLayoutId:   Services.LayoutStore.activeLayoutId
        onLayoutSelected: function(id) { Services.LayoutStore.activeLayoutId = id }
    }
}
