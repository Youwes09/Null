import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // ── State ─────────────────────────────────────────────────────────────
    property var    processes:   []
    property string sortBy:      "cpu"    // "cpu" | "mem"
    property int    selectedPid: -1
    property string filterText:  ""

    readonly property int pollMs: 1000

    readonly property var filtered: {
        var f = filterText.toLowerCase().trim()
        var list = f === "" ? processes : processes.filter(function(p) {
            return p.name.toLowerCase().indexOf(f) !== -1
        })
        return list
    }

    // ── Fetch ─────────────────────────────────────────────────────────────
    Component.onCompleted: pollProc.running = true

    Timer {
        interval: root.pollMs
        running:  true
        repeat:   true
        onTriggered: pollProc.running = true
    }

    // ps -eo pid,pcpu,pmem,comm --sort=-pcpu
    // Output: "  PID %CPU %MEM COMMAND"
    Process {
        id: pollProc
        command: ["sh", "-c", "ps -eo pid,pcpu,pmem,comm --no-headers --sort=-pcpu | head -40"]
        property string buf: ""
        stdout: SplitParser {
            onRead: function(line) {
                pollProc.buf += line + "\n"
            }
        }
        onRunningChanged: {
            if (!running) {
                var lines = pollProc.buf.trim().split("\n")
                pollProc.buf = ""
                var result = []
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].trim().split(/\s+/)
                    if (parts.length < 4) continue
                    var pid  = parseInt(parts[0])
                    var cpu  = parseFloat(parts[1])
                    var mem  = parseFloat(parts[2])
                    var name = parts.slice(3).join(" ")
                    if (isNaN(pid) || isNaN(cpu)) continue
                    result.push({ pid: pid, cpu: cpu, mem: mem, name: name })
                }
                // Sort by selected column
                if (root.sortBy === "mem") {
                    result.sort(function(a,b) { return b.mem - a.mem })
                } else {
                    result.sort(function(a,b) { return b.cpu - a.cpu })
                }
                root.processes = result
            }
        }
    }

    // ── Kill / Terminate ──────────────────────────────────────────────────
    property int _actionPid: -1

    function killProcess(pid) {
        _actionPid = pid
        killProc.command = ["kill", "-9", String(pid)]
        killProc.running = true
    }

    function termProcess(pid) {
        _actionPid = pid
        termProc.command = ["kill", "-15", String(pid)]
        termProc.running = true
    }

    Process {
        id: killProc
        onRunningChanged: if (!running) pollProc.running = true
    }
    Process {
        id: termProc
        onRunningChanged: if (!running) pollProc.running = true
    }

    // ── Helpers ───────────────────────────────────────────────────────────
    function cpuColor(v) {
        if (v > 50) return Qt.rgba(1, 0.45, 0.35, 0.9)
        if (v > 20) return Qt.rgba(1, 0.78, 0.35, 0.9)
        return Services.Theme.accent
    }

    function memColor(v) {
        if (v > 15) return Qt.rgba(1, 0.45, 0.35, 0.9)
        if (v > 7)  return Qt.rgba(1, 0.78, 0.35, 0.9)
        return Qt.rgba(0.49, 0.72, 0.85, 0.9)
    }

    // ── UI ────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         Services.Theme.spacingSm

        // ── Header ────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "PROCESSES"
                font.family:      Services.Theme.fontFamily
                font.pixelSize:   8; font.weight: 700; font.letterSpacing: 1.4
                color:            Services.Theme.textMuted
            }

            Item { Layout.fillWidth: true }

            // Sort toggle
            RowLayout {
                spacing: 3
                Repeater {
                    model: ["CPU", "MEM"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int    index
                        readonly property bool   active: root.sortBy === (index === 0 ? "cpu" : "mem")
                        width:  sortLbl.implicitWidth + 10; height: 18; radius: 4
                        color:        active ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.04)
                        border.color: active ? Services.Theme.accent     : Qt.rgba(1,1,1,0.08)
                        border.width: 1
                        Behavior on color        { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }
                        Text {
                            id: sortLbl; anchors.centerIn: parent
                            text: modelData
                            font.family:  Services.Theme.fontFamily
                            font.pixelSize: 8; font.weight: active ? 600 : 400
                            color: active ? Services.Theme.accent : Services.Theme.textMuted
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.sortBy = index === 0 ? "cpu" : "mem"
                        }
                    }
                }
            }

            // Process count badge
            Rectangle {
                height: 18; radius: 4; width: cntLbl.implicitWidth + 10
                color: Qt.rgba(1,1,1,0.04); border.color: Qt.rgba(1,1,1,0.08); border.width: 1
                Text {
                    id: cntLbl; anchors.centerIn: parent
                    text: root.processes.length + " procs"
                    font.family: Services.Theme.fontFamily; font.pixelSize: 8
                    color: Services.Theme.textMuted
                }
            }
        }

        // ── Column headers ────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: "NAME"
                font.family: Services.Theme.fontFamily; font.pixelSize: 8
                font.weight: 700; font.letterSpacing: 1.0
                color: Qt.rgba(1,1,1,0.2)
                leftPadding: 2
            }
            Text {
                width: 56; text: "CPU"
                font.family: Services.Theme.fontFamily; font.pixelSize: 8
                font.weight: 700; font.letterSpacing: 1.0
                color: root.sortBy === "cpu" ? Services.Theme.accent : Qt.rgba(1,1,1,0.2)
                horizontalAlignment: Text.AlignRight
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            Text {
                width: 56; text: "MEM"
                font.family: Services.Theme.fontFamily; font.pixelSize: 8
                font.weight: 700; font.letterSpacing: 1.0
                color: root.sortBy === "mem" ? Qt.rgba(0.49,0.72,0.85,0.9) : Qt.rgba(1,1,1,0.2)
                horizontalAlignment: Text.AlignRight
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            Item { width: 20 }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

        // ── Process list ──────────────────────────────────────────────────
        Item {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            clip: true

            Text {
                anchors.centerIn: parent
                text: "No processes"
                font.family: Services.Theme.fontFamily; font.pixelSize: 10
                color: Services.Theme.textMuted; opacity: 0.4
                visible: root.filtered.length === 0
            }

            Flickable {
                anchors.fill:  parent
                contentHeight: listCol.implicitHeight
                clip:          true
                flickableDirection: Flickable.VerticalFlick

                ColumnLayout {
                    id: listCol
                    width:   parent.width
                    spacing: 0

                    Repeater {
                        model: root.filtered
                        delegate: Item {
                            required property var modelData
                            required property int index

                            readonly property bool selected: root.selectedPid === modelData.pid
                            readonly property real rowH: 28

                            Layout.fillWidth: true
                            width:  parent ? parent.width : 0
                            height: selected ? rowH + 30 : rowH
                            clip:   true

                            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                            // Row bg
                            Rectangle {
                                width: parent.width; height: parent.rowH
                                color: selected
                                    ? Qt.rgba(1,1,1,0.06)
                                    : rh.containsMouse ? Qt.rgba(1,1,1,0.03) : "transparent"
                                Behavior on color { ColorAnimation { duration: 100 } }
                            }

                            // Separator
                            Rectangle {
                                y: rowH - 1; width: parent.width; height: 1
                                color: Services.Theme.glassBorder; opacity: 0.5
                            }

                            RowLayout {
                                x: 2; y: 0; width: parent.width - 2; height: parent.rowH
                                spacing: 0

                                // Name only (PID shown in subtitle)
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        font.family:    Services.Theme.fontFamily
                                        font.pixelSize: 10
                                        color:          Services.Theme.text
                                        elide:          Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.pid
                                        font.family:    Services.Theme.fontFamily
                                        font.pixelSize: 8
                                        color:          Services.Theme.textMuted
                                    }
                                }

                                // CPU bar + value
                                Item {
                                    width: 56; height: parent.height
                                    ColumnLayout {
                                        anchors.right:          parent.right
                                        anchors.rightMargin:    4
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text {
                                            Layout.alignment: Qt.AlignRight
                                            text: modelData.cpu.toFixed(1) + "%"
                                            font.family:    Services.Theme.fontFamily
                                            font.pixelSize: 10; font.weight: 600
                                            color: root.cpuColor(modelData.cpu)
                                        }
                                        Rectangle {
                                            width: 52; height: 2; radius: 1
                                            Layout.alignment: Qt.AlignRight
                                            color: Qt.rgba(1,1,1,0.07)
                                            Rectangle {
                                                width:  Math.min(1, modelData.cpu / 100) * parent.width
                                                height: parent.height; radius: 1
                                                color:  root.cpuColor(modelData.cpu)
                                                Behavior on width { NumberAnimation { duration: root.pollMs; easing.type: Easing.Linear } }
                                            }
                                        }
                                    }
                                }

                                // MEM bar + value
                                Item {
                                    width: 56; height: parent.height
                                    ColumnLayout {
                                        anchors.right:          parent.right
                                        anchors.rightMargin:    4
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text {
                                            Layout.alignment: Qt.AlignRight
                                            text: modelData.mem.toFixed(1) + "%"
                                            font.family:    Services.Theme.fontFamily
                                            font.pixelSize: 10; font.weight: 600
                                            color: root.memColor(modelData.mem)
                                        }
                                        Rectangle {
                                            width: 52; height: 2; radius: 1
                                            Layout.alignment: Qt.AlignRight
                                            color: Qt.rgba(1,1,1,0.07)
                                            Rectangle {
                                                width:  Math.min(1, modelData.mem / 30) * parent.width
                                                height: parent.height; radius: 1
                                                color:  root.memColor(modelData.mem)
                                                Behavior on width { NumberAnimation { duration: root.pollMs; easing.type: Easing.Linear } }
                                            }
                                        }
                                    }
                                }

                                // Expand chevron
                                Item {
                                    width: 20; height: parent.height
                                    PhosphorIcon {
                                        anchors.centerIn: parent
                                        icon: selected ? "\uE19A" : "\uE19C"
                                        size: 9; clr: Services.Theme.textMuted
                                    }
                                }
                            }

                            // ── Expanded actions ──────────────────────────
                            RowLayout {
                                x: 2; y: parent.rowH + 4
                                width: parent.width - 4
                                spacing: 4
                                visible: selected
                                opacity: selected ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 150 } }

                                Item { Layout.fillWidth: true }

                                // TERM button
                                Rectangle {
                                    height: 22; radius: 5; width: termBtnLbl.implicitWidth + 14
                                    color:        termBtnHov.containsMouse ? Qt.rgba(1,0.78,0.35,0.12) : Qt.rgba(1,1,1,0.04)
                                    border.color: termBtnHov.containsMouse ? Qt.rgba(1,0.78,0.35,0.6)  : Qt.rgba(1,1,1,0.10)
                                    border.width: 1
                                    Behavior on color        { ColorAnimation { duration: 100 } }
                                    Behavior on border.color { ColorAnimation { duration: 100 } }
                                    Text {
                                        id: termBtnLbl; anchors.centerIn: parent
                                        text: "TERM"
                                        font.family:  Services.Theme.fontFamily
                                        font.pixelSize: 9; font.weight: 600; font.letterSpacing: 0.8
                                        color: termBtnHov.containsMouse ? Qt.rgba(1,0.78,0.35,1) : Services.Theme.textMuted
                                        Behavior on color { ColorAnimation { duration: 100 } }
                                    }
                                    MouseArea {
                                        id: termBtnHov; anchors.fill: parent
                                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.termProcess(modelData.pid)
                                            root.selectedPid = -1
                                        }
                                    }
                                }

                                // KILL button
                                Rectangle {
                                    height: 22; radius: 5; width: killBtnLbl.implicitWidth + 14
                                    color:        killBtnHov.containsMouse ? Qt.rgba(1,0.35,0.35,0.15) : Qt.rgba(1,1,1,0.04)
                                    border.color: killBtnHov.containsMouse ? Qt.rgba(1,0.35,0.35,0.7)  : Qt.rgba(1,1,1,0.10)
                                    border.width: 1
                                    Behavior on color        { ColorAnimation { duration: 100 } }
                                    Behavior on border.color { ColorAnimation { duration: 100 } }
                                    Text {
                                        id: killBtnLbl; anchors.centerIn: parent
                                        text: "KILL"
                                        font.family:  Services.Theme.fontFamily
                                        font.pixelSize: 9; font.weight: 600; font.letterSpacing: 0.8
                                        color: killBtnHov.containsMouse ? Qt.rgba(1,0.45,0.45,1) : Services.Theme.textMuted
                                        Behavior on color { ColorAnimation { duration: 100 } }
                                    }
                                    MouseArea {
                                        id: killBtnHov; anchors.fill: parent
                                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.killProcess(modelData.pid)
                                            root.selectedPid = -1
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: rh
                                x: 0; y: 0; width: parent.width; height: parent.rowH
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedPid = selected ? -1 : modelData.pid
                            }
                        }
                    }
                }
            }
        }
    }
}
