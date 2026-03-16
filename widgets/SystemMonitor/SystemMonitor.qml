import QtQuick
import QtQuick.Layouts
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    readonly property var svc:    Services.SysMonService
    readonly property int pollMs: 1000
    readonly property int sparkH: 36

    // Re-order a ring buffer so index 0 = oldest, last = newest
    function ordered(arr, head) {
        return arr.slice(head).concat(arr.slice(0, head))
    }

    Connections {
        target: root.svc
        function onHistoryTickChanged() {
            cpuSpark.advance()
            ramSpark.advance()
            gpuSpark.advance()
        }
    }

    // ── Scroll-spark ─────────────────────────────────────────────────
    component ScrollSpark: Item {
        id: ss
        property var  pts:  []
        property real peak: 100
        property real cr:   0.49
        property real cg:   0.62
        property real cb:   0.49

        clip: true

        function advance() {
            anim.stop()
            cv.requestPaint()
            slide.v = 0
            anim.start()
        }

        QtObject {
            id: slide
            property real v:    0
            readonly property real step: ss.width / Math.max(ss.pts.length - 1, 1)
        }

        NumberAnimation {
            id: anim
            target: slide; property: "v"
            from: 0; to: -slide.step
            duration: root.pollMs
            easing.type: Easing.Linear
        }

        Canvas {
            id: cv
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            width:  parent.width + slide.step
            x:      slide.v
            renderTarget: Canvas.Image

            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                var d = ss.pts
                if (!d || d.length < 2) return
                var n   = d.length
                var max = ss.peak > 0 ? ss.peak : 1
                var vw  = ss.width   // visible width — data maps across this
                ctx.beginPath()
                ctx.strokeStyle = Qt.rgba(ss.cr, ss.cg, ss.cb, 0.85)
                ctx.lineWidth   = 1.5
                ctx.lineJoin    = "round"
                ctx.lineCap     = "round"
                for (var i = 0; i < n; i++) {
                    var px = (i / (n - 1)) * vw
                    var py = height - (d[i] / max) * (height - 2) - 1
                    if (i === 0) ctx.moveTo(px, py)
                    else         ctx.lineTo(px, py)
                }
                // Flat tail: hold last value across the extra step slot
                var tailY = height - (d[n - 1] / max) * (height - 2) - 1
                ctx.lineTo(vw + slide.step, tailY)
                ctx.stroke()
                // Fill under the line down to baseline
                ctx.lineTo(vw + slide.step, height)
                ctx.lineTo(0, height)
                ctx.closePath()
                var g = ctx.createLinearGradient(0, 0, 0, height)
                g.addColorStop(0, Qt.rgba(ss.cr, ss.cg, ss.cb, 0.22))
                g.addColorStop(1, Qt.rgba(ss.cr, ss.cg, ss.cb, 0.00))
                ctx.fillStyle = g
                ctx.fill()
            }
        }
    }

    // ── Layout ───────────────────────────────────────────────────────
    ColumnLayout {
        anchors { fill: parent; margins: 20; topMargin: 24; bottomMargin: 24 }
        spacing: 0

        // ── CPU ──────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "CPU"
                font.family: "Inter"; font.pixelSize: 11
                font.letterSpacing: 2; font.weight: Font.Medium
                color: Qt.rgba(1,1,1,0.32)
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.svc.cpuPercent.toFixed(1) + "%"
                font.family: "Inter"; font.pixelSize: 28; font.weight: Font.Light
                color: "#e8ede8"
            }
        }

        ScrollSpark {
            id: cpuSpark
            Layout.fillWidth: true
            height: root.sparkH
            Layout.topMargin: 4
            pts:  root.ordered(root.svc.cpuHistory, root.svc._cpuHead)
            peak: 100
            cr: 0.49; cg: 0.62; cb: 0.49
        }

        Item {
            Layout.fillWidth: true; height: 2; Layout.topMargin: 4
            Rectangle { anchors.fill: parent; radius: 1; color: Qt.rgba(1,1,1,0.07) }
            Rectangle {
                width: parent.width * Math.min(1, root.svc.cpuPercent / 100)
                height: parent.height; radius: 1
                color: Qt.rgba(0.49,0.62,0.49,1)
                Behavior on width { NumberAnimation { duration: root.pollMs; easing.type: Easing.Linear } }
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.topMargin: 8; Layout.bottomMargin: 8
            height: 1; color: Qt.rgba(1,1,1,0.06)
        }

        // ── RAM ──────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "RAM"
                font.family: "Inter"; font.pixelSize: 11
                font.letterSpacing: 2; font.weight: Font.Medium
                color: Qt.rgba(1,1,1,0.32)
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.svc.ramPercent.toFixed(1) + "%"
                font.family: "Inter"; font.pixelSize: 28; font.weight: Font.Light
                color: "#e8ede8"
            }
        }

        ScrollSpark {
            id: ramSpark
            Layout.fillWidth: true
            height: root.sparkH
            Layout.topMargin: 4
            pts:  root.ordered(root.svc.ramHistory, root.svc._ramHead)
            peak: 100
            cr: 0.49; cg: 0.62; cb: 0.62
        }

        Item {
            Layout.fillWidth: true; height: 2; Layout.topMargin: 4
            Rectangle { anchors.fill: parent; radius: 1; color: Qt.rgba(1,1,1,0.07) }
            Rectangle {
                width: parent.width * Math.min(1, root.svc.ramPercent / 100)
                height: parent.height; radius: 1
                color: Qt.rgba(0.49,0.62,0.62,1)
                Behavior on width { NumberAnimation { duration: root.pollMs; easing.type: Easing.Linear } }
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.topMargin: 8; Layout.bottomMargin: 8
            height: 1; color: Qt.rgba(1,1,1,0.06)
        }

        // ── GPU ──────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "GPU"
                font.family: "Inter"; font.pixelSize: 11
                font.letterSpacing: 2; font.weight: Font.Medium
                color: Qt.rgba(1,1,1,0.32)
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.svc.gpuPercent.toFixed(1) + "%"
                font.family: "Inter"; font.pixelSize: 28; font.weight: Font.Light
                color: "#e8ede8"
            }
        }

        ScrollSpark {
            id: gpuSpark
            Layout.fillWidth: true
            height: root.sparkH
            Layout.topMargin: 4
            pts:  root.ordered(root.svc.gpuHistory, root.svc._gpuHead)
            peak: 100
            cr: 0.62; cg: 0.49; cb: 0.62
        }

        Item {
            Layout.fillWidth: true; height: 2; Layout.topMargin: 4
            Rectangle { anchors.fill: parent; radius: 1; color: Qt.rgba(1,1,1,0.07) }
            Rectangle {
                width: parent.width * Math.min(1, root.svc.gpuPercent / 100)
                height: parent.height; radius: 1
                color: Qt.rgba(0.62,0.49,0.62,1)
                Behavior on width { NumberAnimation { duration: root.pollMs; easing.type: Easing.Linear } }
            }
        }
    }
}
