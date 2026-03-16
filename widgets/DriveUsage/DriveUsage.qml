import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // ── State ─────────────────────────────────────────────────────────────
    // Each entry: { mount, used, total, usedPct, fs }
    property var drives: []

    Component.onCompleted: pollProc.running = true
    Timer { interval: 10000; running: true; repeat: true; onTriggered: pollProc.running = true }

    Process {
        id: pollProc
        // df -h: filesystem, size, used, avail, use%, mountpoint
        command: ["sh", "-c", "df -h --output=target,used,size,pcent,fstype | tail -n +2 | grep -v 'tmpfs\\|devtmpfs\\|efivarfs\\|overlay'"]
        property string buf: ""
        stdout: SplitParser { onRead: function(l) { pollProc.buf += l + "\n" } }
        onRunningChanged: {
            if (running) { buf = ""; return }
            var lines = buf.trim().split("\n")
            var result = []
            for (var i = 0; i < lines.length; i++) {
                var p = lines[i].trim().split(/\s+/)
                if (p.length < 5) continue
                var pct = parseInt(p[3])
                result.push({ mount: p[0], used: p[1], total: p[2], usedPct: isNaN(pct) ? 0 : pct, fs: p[4] })
            }
            root.drives = result
        }
    }

    function usageColor(pct) {
        if (pct > 85) return Qt.rgba(1, 0.45, 0.35, 0.9)
        if (pct > 65) return Qt.rgba(1, 0.78, 0.35, 0.9)
        return Services.Theme.accent
    }

    // ── UI ────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         Services.Theme.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "DRIVES"
                font.family: Services.Theme.fontFamily
                font.pixelSize: 8; font.weight: 700; font.letterSpacing: 1.4
                color: Services.Theme.textMuted
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.drives.length + " mounted"
                font.family: Services.Theme.fontFamily; font.pixelSize: 8
                color: Services.Theme.textMuted
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true

            Text {
                anchors.centerIn: parent
                text: "No drives found"
                font.family: Services.Theme.fontFamily; font.pixelSize: 10
                color: Services.Theme.textMuted; opacity: 0.4
                visible: root.drives.length === 0
            }

            Flickable {
                anchors.fill:  parent
                contentHeight: driveCol.implicitHeight
                clip: true; flickableDirection: Flickable.VerticalFlick
                visible: root.drives.length > 0

                ColumnLayout {
                    id: driveCol
                    width: parent.width; spacing: 8

                    Repeater {
                        model: root.drives
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                PhosphorIcon {
                                    icon: modelData.mount === "/" ? "\uE224" : "\uE220"
                                    size: 10; clr: Services.Theme.textMuted
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.mount
                                    font.family: Services.Theme.fontFamily; font.pixelSize: 10
                                    color: Services.Theme.text; elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.used + " / " + modelData.total
                                    font.family: Services.Theme.fontFamily; font.pixelSize: 9
                                    color: Services.Theme.textMuted
                                }
                                Text {
                                    text: modelData.usedPct + "%"
                                    font.family: Services.Theme.fontFamily
                                    font.pixelSize: 10; font.weight: 600
                                    color: root.usageColor(modelData.usedPct)
                                }
                            }

                            Item {
                                Layout.fillWidth: true; height: 3
                                Rectangle { anchors.fill: parent; radius: 2; color: Qt.rgba(1,1,1,0.07) }
                                Rectangle {
                                    width: Math.min(1, modelData.usedPct / 100) * parent.width
                                    height: parent.height; radius: 2
                                    color: root.usageColor(modelData.usedPct)
                                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
