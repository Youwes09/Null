import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

Item {
    id: root
    anchors.fill: parent

    readonly property var  dev:       UPower.displayDevice
    readonly property real pct:       dev.isLaptopBattery ? Math.round(dev.percentage * 100) : 0
    readonly property bool charging:  !UPower.onBattery
    readonly property bool full:      dev.state === UPowerDeviceState.FullyCharged
    readonly property bool low:       pct <= 20 && UPower.onBattery
    readonly property real watts:     Math.abs(dev.changeRate)
    readonly property real energy:    dev.energy
    readonly property real energyCap: dev.energyCapacity

    readonly property color accentColor: low ? Qt.rgba(0.85, 0.40, 0.40, 1.0) : "#7d9e7d"

    readonly property string battIcon: {
        if (charging)  return "\uE0BC"
        if (pct >= 90) return "\uE7C4"
        if (pct >= 60) return "\uE7C2"
        if (pct >= 35) return "\uE7C0"
        if (pct >= 15) return "\uE7BE"
        if (pct >  0)  return "\uE0CA"
        return "\uE7C6"
    }

    function fmtTime(secs) {
        if (!secs || secs <= 0) return charging ? "Fully charged" : "Calculating..."
        var h = Math.floor(secs / 3600)
        var m = Math.floor((secs % 3600) / 60)
        if (h > 0 && m > 0) return h + "h " + m + "m"
        if (h > 0)           return h + "h"
        return m + "m"
    }

    ColumnLayout {
        anchors { fill: parent; margins: 14 }
        spacing: 0

        Item { Layout.fillHeight: true; Layout.minimumHeight: 0; Layout.maximumHeight: 999; implicitHeight: 2 }

        // ── Arc ──────────────────────────────────────────────────
        Item {
            id:                     arcItem
            Layout.alignment:       Qt.AlignHCenter
            Layout.preferredWidth:  arcSize
            Layout.preferredHeight: arcSize
            readonly property int arcSize: Math.min(root.width, root.height) * 0.68

            Canvas {
                id: arc
                anchors.fill: parent
                // accentColor derives from pct — pctChanged is sufficient for both.
                Connections {
                    target: root
                    function onPctChanged() { arc.requestPaint() }
                }
                Component.onCompleted: requestPaint()
                onPaint: {
                    var ctx   = getContext("2d")
                    var cx    = width / 2; var cy = height / 2
                    var r     = Math.min(cx, cy) - 5
                    var start = -Math.PI * 0.75
                    var sweep =  Math.PI * 1.5
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(cx, cy, r, start, start + sweep)
                    ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.07)
                    ctx.lineWidth = 5; ctx.lineCap = "round"; ctx.stroke()
                    var f = root.pct / 100
                    if (f > 0) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, r, start, start + sweep * Math.min(f, 1.0))
                        ctx.strokeStyle = root.accentColor.toString()
                        ctx.lineWidth = 5; ctx.lineCap = "round"; ctx.stroke()
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text:             root.battIcon
                    font.family:      "Phosphor-Light"
                    font.pixelSize:   arcItem.arcSize * 0.26
                    color:            root.accentColor
                    Behavior on color { ColorAnimation { duration: 300 } }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text:             root.full ? "Full" : root.pct + "%"
                    font.family:      "Inter"
                    font.pixelSize:   arcItem.arcSize * 0.18
                    font.weight:      Font.Light
                    color:            "#e8ede8"
                }
            }
        }

        Item { Layout.fillHeight: true; implicitHeight: 3 }

        // ── Divider ───────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            height: 1
            color:  Qt.rgba(1, 1, 1, 0.06)
        }

        // ── Watt rate bar ─────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text:        root.charging ? "Charging" : "Draw"
                font.family: "Inter"; font.pixelSize: 10
                color:       Qt.rgba(1, 1, 1, 0.30)
            }
            Item { Layout.fillWidth: true }
            Text {
                text:        root.watts.toFixed(1) + " W"
                font.family: "Inter"; font.pixelSize: 10
                color:       root.accentColor
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 3
            Layout.topMargin: 4
            Rectangle {
                anchors.fill: parent; radius: 2
                color: Qt.rgba(1, 1, 1, 0.06)
            }
            Rectangle {
                width:  Math.min(parent.width * (root.watts / 60.0), parent.width)
                height: parent.height; radius: 2
                color:  root.accentColor
                Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }

        Item { Layout.preferredHeight: 6 }

        // ── Energy stored bar ─────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text:        "Stored"
                font.family: "Inter"; font.pixelSize: 10
                color:       Qt.rgba(1, 1, 1, 0.30)
            }
            Item { Layout.fillWidth: true }
            Text {
                text:        root.energy.toFixed(1) + " / " + root.energyCap.toFixed(1) + " Wh"
                font.family: "Inter"; font.pixelSize: 10
                color:       Qt.rgba(1, 1, 1, 0.28)
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 3
            Layout.topMargin: 4
            Rectangle {
                anchors.fill: parent; radius: 2
                color: Qt.rgba(1, 1, 1, 0.06)
            }
            Rectangle {
                width:  root.energyCap > 0
                        ? parent.width * Math.min(root.energy / root.energyCap, 1.0)
                        : 0
                height: parent.height; radius: 2
                color:  Qt.rgba(1, 1, 1, 0.22)
                Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            }
        }

        Item { Layout.preferredHeight: 6 }

        // ── State · time ──────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: {
                    if (root.full)     return "Fully Charged"
                    if (root.charging) return "Charging"
                    if (root.low)      return "Low Battery"
                    return "On Battery"
                }
                font.family: "Inter"; font.pixelSize: 10
                color: root.low ? Qt.rgba(0.85, 0.40, 0.40, 0.75) : Qt.rgba(1, 1, 1, 0.28)
                Behavior on color { ColorAnimation { duration: 300 } }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.fmtTime(UPower.onBattery ? dev.timeToEmpty : dev.timeToFull)
                font.family: "Inter"; font.pixelSize: 10
                color: Qt.rgba(1, 1, 1, 0.28)
                visible: text !== "" && text !== "Fully charged"
            }
        }

        Item { Layout.preferredHeight: 4 }
    }

    Rectangle {
        anchors.fill: parent; radius: 16; color: "transparent"
        border.color: root.charging ? Qt.rgba(0.49, 0.62, 0.49, 0.18)
                    : root.low      ? Qt.rgba(0.85, 0.40, 0.40, 0.18)
                    : "transparent"
        border.width: 1
        Behavior on border.color { ColorAnimation { duration: 400 } }
    }
}
