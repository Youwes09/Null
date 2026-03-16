pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property real cpuPercent: 0.0
    property real ramPercent: 0.0
    property real ramUsed:    0.0
    property real ramTotal:   0.0
    property real gpuPercent: 0.0

    readonly property int historySize: 60

    property var cpuHistory: _initBuf()
    property var ramHistory: _initBuf()
    property var gpuHistory: _initBuf()

    property int _cpuHead: 0
    property int _ramHead: 0
    property int _gpuHead: 0

    // Incrementing this is the only repaint signal sparklines should watch.
    property int historyTick: 0

    property real _lastCpuIdle:  0
    property real _lastCpuTotal: 0

    function _initBuf() {
        var a = []
        for (var i = 0; i < historySize; i++) a.push(0)
        return a
    }

    function _push(arr, head, val) {
        arr[head] = val
        return (head + 1) % historySize
    }

    Timer {
        interval: 1000
        running:  true
        repeat:   true
        triggeredOnStart: true
        onTriggered: {
            stat.reload()
            meminfo.reload()
            gpuFile.reload()
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            var data = text().match(/^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/)
            if (!data) return
            var s      = data.slice(1).map(function(n) { return parseInt(n, 10) })
            var total  = s.reduce(function(a, b) { return a + b }, 0)
            var idle   = s[3] + (s[4] || 0)
            var dTotal = total - root._lastCpuTotal
            var dIdle  = idle  - root._lastCpuIdle
            if (dTotal > 0) {
                root.cpuPercent = Math.round((1 - dIdle / dTotal) * 1000) / 10
                root._cpuHead   = root._push(root.cpuHistory, root._cpuHead, root.cpuPercent)
            }
            root._lastCpuTotal = total
            root._lastCpuIdle  = idle
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            var t     = text()
            var total = parseInt(t.match(/MemTotal:\s*(\d+)/)[1], 10)
            var avail = parseInt(t.match(/MemAvailable:\s*(\d+)/)[1], 10)
            if (total > 0) {
                root.ramTotal   = Math.round(total / 1048576 * 10) / 10
                root.ramUsed    = Math.round((total - avail) / 1048576 * 10) / 10
                root.ramPercent = Math.round((total - avail) / total * 1000) / 10
                root._ramHead   = root._push(root.ramHistory, root._ramHead, root.ramPercent)
            }
            root.historyTick++
        }
    }

    FileView {
        id: gpuFile
        path: "/sys/class/drm/card1/device/gpu_busy_percent"
        onLoaded: {
            var v = parseFloat(text().trim())
            if (!isNaN(v)) {
                root.gpuPercent = Math.min(100, v)
                root._gpuHead   = root._push(root.gpuHistory, root._gpuHead, root.gpuPercent)
            }
        }
    }
}
