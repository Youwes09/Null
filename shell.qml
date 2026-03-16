import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "services" as Services
import "."

ShellRoot {
    Window {
        id: root
        width:   2800
        height:  1800
        visible: true
        title:   "Dashboard"
        color:   "transparent"

        DashboardRoot {
            anchors.fill: parent
        }
    }

    WlSessionLock {
        id: sessionLock

        onLockedChanged: {
            if (!locked) Services.LockService.active = false
        }

        WlSessionLockSurface {
            id: standby
            color: "transparent"

            property real _opacity: 0
            property real _scale:   1.015

            NumberAnimation on _opacity {
                from: 0; to: 1
                duration: 380; easing.type: Easing.OutCubic
                running: true
            }
            NumberAnimation on _scale {
                from: 1.015; to: 1.0
                duration: 380; easing.type: Easing.OutCubic
                running: true
            }

            SequentialAnimation {
                id: exitAnim
                ParallelAnimation {
                    NumberAnimation {
                        target: standby; property: "_opacity"
                        to: 0; duration: 280; easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: standby; property: "_scale"
                        to: 0.97; duration: 280; easing.type: Easing.InCubic
                    }
                }
                ScriptAction { script: { sessionLock.locked = false } }
            }

            Item {
                anchors.fill: parent
                opacity: standby._opacity
                scale:   standby._scale

                Rectangle {
                    anchors.fill: parent
                    color: "#080a09"
                }

                PcbBackground {}

                Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        id: clockText
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.family: "Inter"; font.pixelSize: 64; font.weight: 200
                        font.letterSpacing: 3
                        color: "#e8ede8"
                        Timer {
                            interval: 1000; running: true; repeat: true; triggeredOnStart: true
                            onTriggered: clockText.text = Qt.formatTime(new Date(), "hh:mm")
                        }
                    }

                    Text {
                        id: dateText
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.family: "Inter"; font.pixelSize: 10; font.weight: 400
                        font.letterSpacing: 2.5; color: "#8a9e8a"
                        Timer {
                            interval: 60000; running: true; repeat: true; triggeredOnStart: true
                            onTriggered: dateText.text = Qt.formatDate(new Date(), "dddd, MMMM d").toUpperCase()
                        }
                    }
                }

                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                    text: "Click anywhere to resume"
                    font.family: "Inter"; font.pixelSize: 11; font.letterSpacing: 0.8
                    color: Qt.rgba(1, 1, 1, 0.18)
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.6; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.0; duration: 1800; easing.type: Easing.InOutSine }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.BlankCursor
                    onClicked: exitAnim.start()
                }
            }
        }
    }

    Connections {
        target: Services.LockService
        function onActiveChanged() {
            if (Services.LockService.active) sessionLock.locked = true
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { Services.LockService.lock() }
    }
}
