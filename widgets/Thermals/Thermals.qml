import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // { label, temp, max }
    property var thermals: []
    // { label, rpm, max }
    property var fans: []

    Component.onCompleted: pollProc.running = true
    Timer { interval: 2000; running: true; repeat: true; onTriggered: pollProc.running = true }

    Process {
        id: pollProc
        command: ["sh", "-c",
            "sensors -j 2>/dev/null | python3 -c \"\n" +
            "import json,sys\n" +
            "data=json.load(sys.stdin)\n" +
            "for chip,sensors in data.items():\n" +
            "  for feat,vals in sensors.items():\n" +
            "    if isinstance(vals,dict):\n" +
            "      for k,v in vals.items():\n" +
            "        if 'input' in k and isinstance(v,(int,float)):\n" +
            "          if 'temp' in k or 'temp' in feat.lower():\n" +
            "            high=vals.get(k.replace('input','high'),100)\n" +
            "            print('T|'+feat+'|'+str(round(v,1))+'|'+str(round(high,1)))\n" +
            "          elif 'fan' in k or 'fan' in feat.lower():\n" +
            "            print('F|'+feat+'|'+str(int(v))+'|5000')\n" +
            "\" 2>/dev/null || " +
            "for f in /sys/class/thermal/thermal_zone*/temp; do " +
            "  zone=$(echo $f | grep -oP 'zone\\K[0-9]+'); " +
            "  type=$(cat $(dirname $f)/type 2>/dev/null || echo zone$zone); " +
            "  temp=$(cat $f 2>/dev/null || echo 0); " +
            "  echo \"T|$type|$(echo $temp | awk '{printf \"%.1f\",$1/1000}')|100\"; " +
            "done"]
        property string buf: ""
        stdout: SplitParser { onRead: function(l) { pollProc.buf += l + "\n" } }
        onRunningChanged: {
            if (running) { buf = ""; return }
            var lines = buf.trim().split("\n")
            buf = ""
            var temps = [], fansArr = [], seen = {}
            for (var i = 0; i < lines.length; i++) {
                var p = lines[i].trim().split("|")
                if (p.length < 4) continue
                var key = p[0] + p[1]
                if (seen[key]) continue; seen[key] = true
                if (p[0] === "T") temps.push({ label: p[1], temp: parseFloat(p[2]), max: parseFloat(p[3]) || 100 })
                if (p[0] === "F") fansArr.push({ label: p[1], rpm: parseInt(p[2]), max: parseInt(p[3]) || 5000 })
            }
            root.thermals = temps
            root.fans     = fansArr
        }
    }

    function tempColor(t, max) {
        var pct = t / max
        if (pct > 0.85) return Qt.rgba(1, 0.35, 0.35, 0.9)
        if (pct > 0.65) return Qt.rgba(1, 0.78, 0.35, 0.9)
        return Services.Theme.accent
    }

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         Services.Theme.spacingSm

        Text { text: "THERMALS"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 700; font.letterSpacing: 1.4; color: Services.Theme.textMuted }
        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true

            Flickable {
                anchors.fill: parent; contentHeight: thermalCol.implicitHeight
                clip: true; flickableDirection: Flickable.VerticalFlick

                ColumnLayout {
                    id: thermalCol; width: parent.width; spacing: 8

                    Repeater {
                        model: root.thermals
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: modelData.label; font.family: Services.Theme.fontFamily; font.pixelSize: 9; color: Services.Theme.textMuted; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: modelData.temp.toFixed(1) + "°C"; font.family: Services.Theme.fontFamily; font.pixelSize: 10; font.weight: 600; color: root.tempColor(modelData.temp, modelData.max) }
                            }
                            Item {
                                Layout.fillWidth: true; height: 3
                                Rectangle { anchors.fill: parent; radius: 2; color: Qt.rgba(1,1,1,0.07) }
                                Rectangle {
                                    width: Math.min(1, modelData.temp / modelData.max) * parent.width
                                    height: parent.height; radius: 2
                                    color: root.tempColor(modelData.temp, modelData.max)
                                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder; visible: root.fans.length > 0 }

                    Repeater {
                        model: root.fans
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true; spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                PhosphorIcon { icon: "\uE1B6"; size: 10; clr: Services.Theme.textMuted }
                                Text { text: modelData.label; font.family: Services.Theme.fontFamily; font.pixelSize: 9; color: Services.Theme.textMuted; Layout.fillWidth: true; leftPadding: 4; elide: Text.ElideRight }
                                Text { text: modelData.rpm + " RPM"; font.family: Services.Theme.fontFamily; font.pixelSize: 10; font.weight: 600; color: Qt.rgba(0.49,0.72,0.85,0.9) }
                            }
                            Item {
                                Layout.fillWidth: true; height: 3
                                Rectangle { anchors.fill: parent; radius: 2; color: Qt.rgba(1,1,1,0.07) }
                                Rectangle {
                                    width: Math.min(1, modelData.rpm / modelData.max) * parent.width
                                    height: parent.height; radius: 2; color: Qt.rgba(0.49,0.72,0.85,0.9)
                                    Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }

                    Text { visible: root.thermals.length === 0; text: "No sensor data"; font.family: Services.Theme.fontFamily; font.pixelSize: 10; color: Services.Theme.textMuted; opacity: 0.4 }
                }
            }
        }
    }
}
