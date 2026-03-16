import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // ── State ─────────────────────────────────────────────────────────────────
    property int  setHours:   0
    property int  setMinutes: 25
    property int  setSeconds: 0
    property int  setMs:      0

    // remaining in milliseconds internally
    property int  remaining:  totalMs()
    property bool running:    false
    property bool done:       false

    function totalMs() {
        return (root.setHours * 3600 + root.setMinutes * 60 + root.setSeconds) * 1000
                + root.setMs
    }
    function progress() {
        var t = totalMs()
        return t > 0 ? root.remaining / t : 0
    }

    function toggle() {
        if (root.done) { root.done = false; root.remaining = totalMs() }
        root.running = !root.running
    }
    function reset() {
        root.running   = false
        root.done      = false
        root.remaining = totalMs()
    }

    // Sync remaining when any set value changes while stopped
    onSetHoursChanged:   if (!root.running) { root.done = false; root.remaining = totalMs() }
    onSetMinutesChanged: if (!root.running) { root.done = false; root.remaining = totalMs() }
    onSetSecondsChanged: if (!root.running) { root.done = false; root.remaining = totalMs() }
    onSetMsChanged:      if (!root.running) { root.done = false; root.remaining = totalMs() }

    // Tick every 100ms for smooth ms display
    Timer {
        interval: 100; running: root.running; repeat: true
        onTriggered: {
            if (root.remaining > 100) {
                root.remaining -= 100
            } else {
                root.remaining = 0
                root.running   = false
                root.done      = true
                notifyProc.running = true
            }
        }
    }

    Process {
        id: notifyProc
        command: ["notify-send", "-u", "normal", "-t", "5000",
                  "Timer", "Session complete"]
    }

    // ── Arc display text ──────────────────────────────────────────────────────
    readonly property int dispH:  Math.floor(root.remaining / 3600000)
    readonly property int dispM:  Math.floor((root.remaining % 3600000) / 60000)
    readonly property int dispS:  Math.floor((root.remaining % 60000)   / 1000)
    readonly property int dispMs: Math.floor((root.remaining % 1000)    / 100)

    // ── Root layout ───────────────────────────────────────────────────────────
    RowLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         12
        implicitHeight:  parent.height

        // ── Arc ───────────────────────────────────────────────────────────────
        Item {
            id:     arcArea
            Layout.fillHeight:     true
            Layout.preferredWidth: height

            Canvas {
                anchors.fill: parent; anchors.margins: 4
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(width/2, height/2, Math.min(width,height)/2 - 5, 0, Math.PI*2)
                    ctx.strokeStyle = Qt.rgba(1,1,1,0.08)
                    ctx.lineWidth   = 5
                    ctx.stroke()
                }
            }

            Canvas {
                id: progressArc
                anchors.fill: parent; anchors.margins: 4
                property real prog:   root.progress()
                property bool isDone: root.done
                onProgChanged:   requestPaint()
                onIsDoneChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var p = root.progress()
                    if (p <= 0 && !root.done) return
                    ctx.beginPath()
                    ctx.arc(width/2, height/2, Math.min(width,height)/2 - 5,
                            -Math.PI/2,
                            -Math.PI/2 - p * Math.PI*2,
                            true)
                    ctx.strokeStyle = root.done ? Qt.rgba(1,0.45,0.45,0.85) : "#7d9e7d"
                    ctx.lineWidth   = 5
                    ctx.lineCap     = "round"
                    ctx.stroke()
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 3

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: {
                        var h  = root.dispH
                        var m  = root.dispM
                        var s  = root.dispS
                        var ms = root.dispMs
                        var base = (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
                        if (h > 0) base = h + ":" + base
                        return base
                    }
                    font.family:    Services.Theme.fontFamily
                    font.pixelSize: Math.max(10, arcArea.height * 0.17)
                    font.weight:    300
                    color:          root.done ? Qt.rgba(1,0.45,0.45,0.85) : "#e8ede8"
                    Behavior on color { ColorAnimation { duration: 300 } }
                }

                // Milliseconds under the main time
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "." + root.dispMs
                    font.family:    Services.Theme.fontFamily
                    font.pixelSize: Math.max(6, arcArea.height * 0.09)
                    font.weight:    300
                    color:          Qt.rgba(1,1,1,0.30)
                    visible:        root.setMs > 0 || root.running || root.done
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:               root.done ? "DONE" : root.running ? "RUNNING" : "PAUSED"
                    font.family:        Services.Theme.fontFamily
                    font.pixelSize:     Math.max(6, arcArea.height * 0.09)
                    font.weight:        700
                    font.letterSpacing: 1.2
                    color:              root.done    ? Qt.rgba(1,0.45,0.45,0.6)
                                      : root.running ? "#7d9e7d"
                                      : Services.Theme.textMuted
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }

        // ── Right panel ───────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing:           0

            Text {
                text:               "TIMER"
                font.family:        Services.Theme.fontFamily
                font.pixelSize:     8
                font.weight:        700
                font.letterSpacing: 1.4
                color:              Services.Theme.textMuted
                Layout.bottomMargin: 8
            }

            // ── Picker box ────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth:  true
                Layout.fillHeight: true
                radius:            8
                color:             Qt.rgba(1,1,1,0.04)
                border.color:      Qt.rgba(1,1,1,0.08)
                border.width:      1

                // Four spinners centred: HH : MM : SS . ms
                RowLayout {
                    anchors.centerIn: parent
                    spacing:          2

                    Spinner {
                        label:    "H"
                        value:    root.setHours
                        minVal:   0; maxVal: 23; step: 1
                        onUp:   root.setHours = Math.min(23, root.setHours + 1)
                        onDown: root.setHours = Math.max(0,  root.setHours - 1)
                    }

                    Sep { text: ":" }

                    Spinner {
                        label:    "M"
                        value:    root.setMinutes
                        minVal:   0; maxVal: 59; step: 1
                        onUp:   root.setMinutes = Math.min(59, root.setMinutes + 1)
                        onDown: root.setMinutes = Math.max(0,  root.setMinutes - 1)
                    }

                    Sep { text: ":" }

                    Spinner {
                        label:    "S"
                        value:    root.setSeconds
                        minVal:   0; maxVal: 59; step: 5
                        onUp:   root.setSeconds = Math.min(59, root.setSeconds + 5)
                        onDown: root.setSeconds = Math.max(0,  root.setSeconds - 5)
                    }

                    Sep { text: "." }

                    Spinner {
                        label:    "ms"
                        value:    root.setMs
                        minVal:   0; maxVal: 900; step: 100
                        onUp:   root.setMs = Math.min(900, root.setMs + 100)
                        onDown: root.setMs = Math.max(0,   root.setMs - 100)
                        displayText: (root.setMs / 100).toString()
                    }
                }
            }

            // ── Buttons ───────────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing:          6

                Rectangle {
                    Layout.fillWidth: true
                    height: 28; radius: 7
                    color:        playMa.containsMouse
                                  ? Qt.rgba(0.49,0.62,0.49,0.22)
                                  : Qt.rgba(0.49,0.62,0.49,0.12)
                    border.color: "#7d9e7d"; border.width: 1
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Text {
                        anchors.centerIn: parent
                        text:        root.running ? "\uE39E" : "\uE3D0"
                        font.family: "Phosphor-Light"; font.pixelSize: 14
                        color:       "#7d9e7d"
                    }
                    MouseArea {
                        id: playMa; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggle()
                    }
                }

                Rectangle {
                    width: 28; height: 28; radius: 7
                    color:        resetMa.containsMouse ? Qt.rgba(1,1,1,0.08) : Qt.rgba(1,1,1,0.03)
                    border.color: Qt.rgba(1,1,1,0.08); border.width: 1
                    Behavior on color { ColorAnimation { duration: 130 } }
                    Text {
                        anchors.centerIn: parent
                        text:        "\uE1A0"
                        font.family: "Phosphor-Light"; font.pixelSize: 13
                        color:       Qt.rgba(1,1,1,0.35)
                    }
                    MouseArea {
                        id: resetMa; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.reset()
                    }
                }
            }
        }
    }

    // ── Spinner component ─────────────────────────────────────────────────────
    component Spinner: Column {
        id: sp
        spacing: 4
        Layout.alignment: Qt.AlignVCenter

        property int    value:       0
        property int    minVal:      0
        property int    maxVal:      59
        property int    step:        1
        property string label:       ""
        property string displayText: (value < 10 && maxVal >= 10) ? "0" + value : value.toString()

        signal up()
        signal down()

        // Up button
        Item {
            width: 32; height: 16; anchors.horizontalCenter: parent.horizontalCenter
            Text {
                anchors.centerIn: parent
                text:        "\uE12C"
                font.family: "Phosphor-Light"; font.pixelSize: 11
                color:       upMa.containsMouse ? "#7d9e7d" : Qt.rgba(1,1,1,0.20)
                Behavior on color { ColorAnimation { duration: 100 } }
            }
            MouseArea {
                id: upMa; anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked:      sp.up()
                onPressAndHold: upRpt.running = true
                onReleased:     upRpt.running = false
            }
            Timer { id: upRpt; interval: 100; repeat: true; onTriggered: sp.up() }
        }

        // Value
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:                sp.displayText
            font.family:         Services.Theme.fontFamily
            font.pixelSize:      18
            font.weight:         300
            color:               "#e8ede8"
            horizontalAlignment: Text.AlignHCenter
        }

        // Down button
        Item {
            width: 32; height: 16; anchors.horizontalCenter: parent.horizontalCenter
            Text {
                anchors.centerIn: parent
                text:        "\uE126"
                font.family: "Phosphor-Light"; font.pixelSize: 11
                color:       dnMa.containsMouse ? "#7d9e7d" : Qt.rgba(1,1,1,0.20)
                Behavior on color { ColorAnimation { duration: 100 } }
            }
            MouseArea {
                id: dnMa; anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked:      sp.down()
                onPressAndHold: dnRpt.running = true
                onReleased:     dnRpt.running = false
            }
            Timer { id: dnRpt; interval: 100; repeat: true; onTriggered: sp.down() }
        }

        // Unit label
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:               sp.label
            font.family:        Services.Theme.fontFamily
            font.pixelSize:     7
            font.weight:        700
            font.letterSpacing: 1.0
            color:              Services.Theme.textMuted
        }
    }

    // ── Separator component ───────────────────────────────────────────────────
    component Sep: Text {
        Layout.alignment: Qt.AlignVCenter
        bottomPadding:    10
        font.family:      Services.Theme.fontFamily
        font.pixelSize:   18
        font.weight:      300
        color:            Qt.rgba(1,1,1,0.18)
    }
}
