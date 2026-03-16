import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // Each core: { core, freq, max }
    property var cores: []
    property string governor: ""

    Component.onCompleted: pollProc.running = true
    Timer { interval: 2000; running: true; repeat: true; onTriggered: pollProc.running = true }

    Process {
        id: pollProc
        command: ["sh", "-c",
            "for i in /sys/devices/system/cpu/cpu[0-9]*/cpufreq; do " +
            "  core=$(echo $i | grep -oP 'cpu\\K[0-9]+'); " +
            "  freq=$(cat $i/scaling_cur_freq 2>/dev/null || echo 0); " +
            "  max=$(cat $i/cpuinfo_max_freq 2>/dev/null || cat $i/scaling_max_freq 2>/dev/null || echo 1); " +
            "  echo \"$core $freq $max\"; " +
            "done; " +
            "cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo unknown"]
        property string buf: ""
        stdout: SplitParser { onRead: function(l) { pollProc.buf += l + "\n" } }
        onRunningChanged: {
            if (running) { buf = ""; return }
            var lines = buf.trim().split("\n")
            buf = ""
            var result = [], gov = ""
            for (var i = 0; i < lines.length; i++) {
                var p = lines[i].trim().split(/\s+/)
                if (p.length === 3) {
                    var freq = parseInt(p[1]) / 1000  // MHz
                    var max  = parseInt(p[2]) / 1000
                    result.push({ core: parseInt(p[0]), freq: freq, max: max, pct: max > 0 ? freq / max : 0 })
                } else if (p.length === 1 && p[0] !== "") {
                    gov = p[0]
                }
            }
            result.sort(function(a,b) { return a.core - b.core })
            root.cores    = result
            root.governor = gov
        }
    }

    // Ryzen AI 9 HX 370: 8x Zen 5 (threads 0-15) + 4x Zen 5c (threads 16-23)
    function coreLabel(logicalCpu) {
        return logicalCpu >= 16 ? "Z5c" : "Z5"
    }

    function freqColor(pct) {
        if (pct > 0.85) return Qt.rgba(1, 0.45, 0.35, 0.9)
        if (pct > 0.60) return Qt.rgba(1, 0.78, 0.35, 0.9)
        return Services.Theme.accent
    }

    function fmtFreq(mhz) {
        return mhz >= 1000 ? (mhz / 1000).toFixed(2) + " GHz" : Math.round(mhz) + " MHz"
    }

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         Services.Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Text { text: "CPU CLOCK"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 700; font.letterSpacing: 1.4; color: Services.Theme.textMuted }
            Item { Layout.fillWidth: true }
            Text { text: root.governor; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Services.Theme.accent; visible: root.governor !== "" }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true

            Flickable {
                anchors.fill: parent; contentHeight: coreCol.implicitHeight
                clip: true; flickableDirection: Flickable.VerticalFlick

                ColumnLayout {
                    id: coreCol; width: parent.width; spacing: 6

                    Repeater {
                        model: root.cores
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                RowLayout { spacing: 4; Layout.minimumWidth: 54
                                    Text { text: "C" + modelData.core; font.family: Services.Theme.fontFamily; font.pixelSize: 9; color: Services.Theme.textMuted }
                                    Text { text: root.coreLabel(modelData.core); font.family: Services.Theme.fontFamily; font.pixelSize: 7; font.weight: 700; color: modelData.core >= 16 ? Qt.rgba(0.55,0.75,1.0,0.65) : Qt.rgba(0.49,0.78,0.49,0.65) }
                                }
                                Item { Layout.fillWidth: true }
                                Text { text: root.fmtFreq(modelData.freq); font.family: Services.Theme.fontFamily; font.pixelSize: 10; font.weight: 600; color: root.freqColor(modelData.pct) }
                            }

                            Item {
                                Layout.fillWidth: true; height: 3
                                Rectangle { anchors.fill: parent; radius: 2; color: Qt.rgba(1,1,1,0.07) }
                                Rectangle {
                                    width: modelData.pct * parent.width; height: parent.height; radius: 2
                                    color: root.freqColor(modelData.pct)
                                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
