import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    anchors.fill: parent

    // ── WiFi state ────────────────────────────────────────────────────────
    property bool   wifiEnabled:    true
    property bool   wifiUp:         false
    property string activeSSID:     ""
    property int    activeSignal:   0
    property string ipAddr:         ""
    property var    networks:       []
    property string wifiConnecting: ""
    property string wifiError:      ""
    property string pendingSSID:    ""
    property bool   needsPassword:  false
    property string passwordBuffer: ""

    // ── Bandwidth ─────────────────────────────────────────────────────────
    property real rxRate:  0
    property real txRate:  0
    property real _prevRx: 0
    property real _prevTx: 0
    property real rxPeak:  1024
    property real txPeak:  1024

    readonly property int pollMs:   2000
    readonly property int histSize: 30
    property var rxHistory: _initBuf()
    property var txHistory: _initBuf()
    property int _rxHead:   0
    property int _txHead:   0

    function _initBuf() { var a = []; for (var i = 0; i < histSize; i++) a.push(0); return a }
    function _push(arr, head, val) { arr[head] = val; return (head + 1) % histSize }
    function _ordered(arr, head)   { return arr.slice(head).concat(arr.slice(0, head)) }

    // ── Bluetooth state ───────────────────────────────────────────────────
    property bool   btEnabled:    false
    property bool   discovering:  false
    property var    btDevices:    []
    property string btConnecting: ""
    property string btError:      ""

    // ── Icons ─────────────────────────────────────────────────────────────
    readonly property string icoWifiHigh:   "\uE4EA"
    readonly property string icoWifiMed:    "\uE4EE"
    readonly property string icoWifiLow:    "\uE4EC"
    readonly property string icoWifiOff:    "\uE4F2"
    readonly property string icoLock:       "\uE2FA"
    readonly property string icoLink:       "\uE2E2"
    readonly property string icoLinkBreak:  "\uE2E4"
    readonly property string icoBt:         "\uE0DA"
    readonly property string icoBtConn:     "\uE0DC"
    readonly property string icoBtSlash:    "\uE0DE"
    readonly property string icoSearch:     "\uE30C"

    function signalIcon(s)  {
        if (s >= 70) return icoWifiHigh
        if (s >= 40) return icoWifiMed
        if (s >= 15) return icoWifiLow
        return icoWifiOff
    }
    function signalColor(s) {
        if (s >= 60) return "#7d9e7d"
        if (s >= 35) return Qt.rgba(0.85,0.75,0.40,1)
        return Qt.rgba(0.85,0.40,0.40,1)
    }
    function fmtRate(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps >= 1024)    return (bps / 1024).toFixed(0)    + " KB/s"
        return bps.toFixed(0) + " B/s"
    }
    function btDeviceIcon(dev) {
        if (dev.connected) return icoBtConn
        if (dev.paired)    return icoBt
        return icoBtSlash
    }

    // ── Spark component ───────────────────────────────────────────────────
    component Spark: Item {
        id: ss
        property var  pts:  []
        property real peak: 1
        property real cr:   0.49
        property real cg:   0.62
        property real cb:   0.49
        clip: true

        function advance() { anim.stop(); cv.requestPaint(); slide.v = 0; anim.start() }

        QtObject {
            id: slide
            property real v: 0
            readonly property real step: ss.width / Math.max(ss.pts.length - 1, 1)
        }
        NumberAnimation {
            id: anim; target: slide; property: "v"
            from: 0; to: -slide.step; duration: root.pollMs; easing.type: Easing.Linear
        }
        Canvas {
            id: cv
            anchors.top: parent.top; anchors.bottom: parent.bottom
            width: parent.width + slide.step; x: slide.v
            renderTarget: Canvas.Image
            onPaint: {
                var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                var d = ss.pts; if (!d || d.length < 2) return
                var n = d.length, max = ss.peak > 0 ? ss.peak : 1, vw = ss.width
                var tailY = height - (d[n-1] / max) * (height - 2) - 1
                ctx.beginPath(); ctx.moveTo(0, height)
                for (var i = 0; i < n; i++) {
                    var px = (i / (n-1)) * vw
                    var py = height - (d[i] / max) * (height - 2) - 1
                    ctx.lineTo(px, py)
                }
                ctx.lineTo(vw + slide.step, tailY); ctx.lineTo(vw + slide.step, height); ctx.closePath()
                var g = ctx.createLinearGradient(0, 0, 0, height)
                g.addColorStop(0, Qt.rgba(ss.cr, ss.cg, ss.cb, 0.20))
                g.addColorStop(1, Qt.rgba(ss.cr, ss.cg, ss.cb, 0.00))
                ctx.fillStyle = g; ctx.fill()
                ctx.beginPath(); ctx.strokeStyle = Qt.rgba(ss.cr, ss.cg, ss.cb, 0.85)
                ctx.lineWidth = 1.5; ctx.lineJoin = "round"; ctx.lineCap = "round"
                for (var j = 0; j < n; j++) {
                    var sx = (j / (n-1)) * vw
                    var sy = height - (d[j] / max) * (height - 2) - 1
                    if (j === 0) ctx.moveTo(sx, sy); else ctx.lineTo(sx, sy)
                }
                ctx.lineTo(vw + slide.step, tailY); ctx.stroke()
            }
        }
    }

    // ── Toggle component ──────────────────────────────────────────────────
    component Toggle: Item {
        id: tog
        property bool on: false
        signal toggled()
        width: 46; height: 26
        Rectangle {
            anchors.fill: parent; radius: 13
            color: tog.on ? "#7d9e7d" : Qt.rgba(1,1,1,0.10)
            Behavior on color { ColorAnimation { duration: 200 } }
            Rectangle {
                width: 20; height: 20; radius: 10
                anchors.verticalCenter: parent.verticalCenter
                x: tog.on ? parent.width - width - 3 : 3
                color: "#ffffff"
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tog.toggled() }
    }

    // ── Processes ─────────────────────────────────────────────────────────
    // Active connection watcher - fast, reliable wifiUp/activeSSID/activeSignal
    Process {
        id: wifiProc
        command: ["sh", "-c",
            "nmcli -f IN-USE,SSID,SIGNAL dev wifi 2>/dev/null | " +
            "awk 'NR==1{next} $1==\"*\"{print $2\" \"$3; exit}'"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { wifiProc.buf += d } }
        onExited: function() {
            var out = wifiProc.buf.trim(); wifiProc.buf = ""
            if (!out) { root.wifiUp = false; root.activeSSID = ""; root.activeSignal = 0; return }
            var idx = out.lastIndexOf(" ")
            root.activeSSID   = out.slice(0, idx)
            root.activeSignal = parseInt(out.slice(idx + 1)) || 0
            root.wifiUp       = root.activeSSID !== "" && root.activeSSID !== "--"
        }
    }

    // Network list scanner - populates available networks for the list view
    Process {
        id: wifiScanProc
        command: ["sh", "-c",
            "nmcli --terse --escape no -f IN-USE,SSID,SIGNAL,SECURITY dev wifi 2>/dev/null | " +
            "awk -F: 'NF>=4 && $2!=\"\" && $2!=\"--\" {" +
            "  active=($1==\"*\")?1:0; " +
            "  print active\"|\"$2\"|\"$3\"|\"($4!=\"\"&&$4!=\" \"?1:0)" +
            "}'"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { wifiScanProc.buf += d } }
        onExited: function() {
            var lines = wifiScanProc.buf.split("\n"); wifiScanProc.buf = ""
            var nets = [], seen = {}
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim(); if (!l) continue
                var p = l.split("|"); if (p.length < 4) continue
                if (seen[p[1]]) continue; seen[p[1]] = true
                nets.push({ active: p[0]==="1", ssid: p[1], signal: parseInt(p[2])||0, secure: p[3]==="1" })
            }
            nets.sort(function(a,b) { if (a.active !== b.active) return a.active?-1:1; return b.signal-a.signal })
            root.networks = nets
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { radioProc.buf += d } }
        onExited: function() { root.wifiEnabled = radioProc.buf.trim() === "enabled"; radioProc.buf = "" }
    }

    Process {
        id: ipProc
        command: ["sh", "-c", "ip -4 addr show | awk '/inet / && !/127\\./{print $2}' | cut -d/ -f1 | head -1"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { ipProc.buf += d } }
        onExited: function() { root.ipAddr = ipProc.buf.trim(); ipProc.buf = "" }
    }

    Process {
        id: netStatsProc
        command: ["sh", "-c",
            "iface=$(nmcli -t -f device,type dev 2>/dev/null | awk -F: '$2~/wifi|wireless/{print $1}' | head -1); " +
            "[ -z \"$iface\" ] && echo '0 0' && exit 0; " +
            "rx=$(cat /sys/class/net/$iface/statistics/rx_bytes 2>/dev/null || echo 0); " +
            "tx=$(cat /sys/class/net/$iface/statistics/tx_bytes 2>/dev/null || echo 0); " +
            "echo \"$rx $tx\""]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { netStatsProc.buf += d } }
        onExited: function() {
            var out = netStatsProc.buf.trim(); netStatsProc.buf = ""
            if (!out) return
            var p = out.split(" "), rx = parseFloat(p[0])||0, tx = parseFloat(p[1])||0
            if (root._prevRx > 0) {
                var dr = Math.max(0, rx - root._prevRx), dt = Math.max(0, tx - root._prevTx)
                root.rxRate = dr; root.txRate = dt
                if (dr > root.rxPeak) root.rxPeak = dr * 1.2
                if (dt > root.txPeak) root.txPeak = dt * 1.2
                root._rxHead = root._push(root.rxHistory, root._rxHead, dr)
                root._txHead = root._push(root.txHistory, root._txHead, dt)
                rxSpark.advance(); txSpark.advance()
            }
            root._prevRx = rx; root._prevTx = tx
        }
    }

    Process {
        id: radioToggleProc
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { radioToggleProc.buf += d } }
        onExited: function() {
            radioToggleProc.buf = ""
            Qt.callLater(function() { radioProc.running = true; wifiProc.running = true; wifiScanProc.running = true })
        }
    }

    Process {
        id: wifiConnectProc
        property string buf: ""; property string errBuf: ""
        stdout: SplitParser { onRead: function(d) { wifiConnectProc.buf += d } }
        stderr: SplitParser { onRead: function(d) { wifiConnectProc.errBuf += d } }
        onExited: function(code) {
            wifiConnectProc.buf = ""; wifiConnectProc.errBuf = ""
            root.wifiConnecting = ""
            if (code !== 0) { root.wifiError = "Wrong password or failed"; wifiErrTimer.start() }
            Qt.callLater(function() { wifiProc.running = true; wifiScanProc.running = true; ipProc.running = true })
        }
    }

    Process {
        id: wifiDisconnectProc
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { wifiDisconnectProc.buf += d } }
        onExited: function() {
            wifiDisconnectProc.buf = ""
            Qt.callLater(function() { wifiProc.running = true; wifiScanProc.running = true; ipProc.running = true })
        }
    }

    // ── BT processes ──────────────────────────────────────────────────────
    Process {
        id: btStatusProc
        command: ["sh", "-c", "bluetoothctl show | awk '/Powered:/{p=$2} /Discovering:/{d=$2} END{print p\" \"d}'"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { btStatusProc.buf += d } }
        onExited: function() {
            var p = btStatusProc.buf.trim().split(" ")
            root.btEnabled = p[0]==="yes"; root.discovering = p[1]==="yes"
            btStatusProc.buf = ""
        }
    }

    Process {
        id: btDevicesProc
        command: ["sh", "-c",
            "bluetoothctl devices | awk '{mac=$2; $1=$2=\"\"; name=substr($0,3)} " +
            "{ cmd=\"bluetoothctl info \" mac; conn=\"no\"; pair=\"no\"; " +
            "  while((cmd | getline line) > 0) { " +
            "    if(line ~ /Connected: yes/) conn=\"yes\"; " +
            "    if(line ~ /Paired: yes/)    pair=\"yes\"; " +
            "  } close(cmd); print mac\"|\"name\"|\"conn\"|\"pair " +
            "}'"]
        property string buf: ""
        stdout: SplitParser { onRead: function(d) { btDevicesProc.buf += d } }
        onExited: function() {
            var lines = btDevicesProc.buf.split("\n"); btDevicesProc.buf = ""
            var devs = []
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim(); if (!l) continue
                var p = l.split("|"); if (p.length < 4) continue
                devs.push({ mac: p[0], name: p[1]||p[0], connected: p[2]==="yes", paired: p[3]==="yes" })
            }
            devs.sort(function(a,b) {
                if (a.connected !== b.connected) return b.connected - a.connected
                if (a.paired !== b.paired)       return b.paired - a.paired
                return a.name.localeCompare(b.name)
            })
            root.btDevices = devs
        }
    }

    Process {
        id: btPowerProc; property string buf: ""
        stdout: SplitParser { onRead: function(d) { btPowerProc.buf += d } }
        onExited: function() {
            btPowerProc.buf = ""
            Qt.callLater(function() { btStatusProc.running = true; btDevicesProc.running = true })
        }
    }

    Process {
        id: btScanProc; property string buf: ""
        stdout: SplitParser { onRead: function(d) { btScanProc.buf += d } }
        onExited: function() {
            btScanProc.buf = ""
            Qt.callLater(function() { btStatusProc.running = true; btDevicesProc.running = true })
        }
    }

    Process {
        id: btConnectProc; property string buf: ""; property string errBuf: ""
        stdout: SplitParser { onRead: function(d) { btConnectProc.buf += d } }
        stderr: SplitParser { onRead: function(d) { btConnectProc.errBuf += d } }
        onExited: function(code) {
            var out = btConnectProc.buf + btConnectProc.errBuf
            btConnectProc.buf = ""; btConnectProc.errBuf = ""
            root.btConnecting = ""
            if (code !== 0 || out.indexOf("Failed") >= 0) { root.btError = "Failed to connect"; btErrTimer.start() }
            Qt.callLater(function() { btDevicesProc.running = true })
        }
    }

    Process {
        id: btDisconnectProc; property string buf: ""
        stdout: SplitParser { onRead: function(d) { btDisconnectProc.buf += d } }
        onExited: function() {
            btDisconnectProc.buf = ""; root.btConnecting = ""
            Qt.callLater(function() { btDevicesProc.running = true })
        }
    }

    Timer { interval: 8000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!wifiProc.running)     wifiProc.running     = true
            if (!wifiScanProc.running) wifiScanProc.running = true
            if (!radioProc.running)    radioProc.running    = true
            if (!ipProc.running)       ipProc.running       = true
            if (!btStatusProc.running) btStatusProc.running = true
            if (!btDevicesProc.running) btDevicesProc.running = true
        }
    }
    Timer { interval: pollMs; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { if (!netStatsProc.running) netStatsProc.running = true }
    }
    Timer { id: wifiErrTimer; interval: 4000; onTriggered: root.wifiError = "" }
    Timer { id: btErrTimer;   interval: 4000; onTriggered: root.btError   = "" }

    function tryConnect(ssid, secure) {
        root.wifiError = ""
        if (secure) { root.pendingSSID = ssid; root.passwordBuffer = ""; root.needsPassword = true }
        else { root.wifiConnecting = ssid; wifiConnectProc.command = ["nmcli","dev","wifi","connect",ssid]; wifiConnectProc.running = true }
    }
    function connectWithPassword() {
        if (root.passwordBuffer.length < 1) return
        root.wifiConnecting = root.pendingSSID; root.needsPassword = false
        wifiConnectProc.command = ["nmcli","dev","wifi","connect",root.pendingSSID,"password",root.passwordBuffer]
        wifiConnectProc.running = true
        root.passwordBuffer = ""; root.pendingSSID = ""
    }
    function btConnect(mac, paired) {
        root.btConnecting = mac; root.btError = ""
        var action = paired ? "connect" : "pair"
        btConnectProc.command = ["sh", "-c", "echo -e '" + action + " " + mac + "\n' | bluetoothctl"]
        btConnectProc.running = true
    }
    function btDisconnect(mac) {
        root.btConnecting = mac
        btDisconnectProc.command = ["sh", "-c", "echo -e 'disconnect " + mac + "\n' | bluetoothctl"]
        btDisconnectProc.running = true
    }



    // ── UI ────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors { fill: parent; margins: 14 }
        spacing: 0

        // ══ WiFi half ═════════════════════════════════════════════════════
        Item {
Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 2

            // Main wifi view
            ColumnLayout {
                anchors.fill: parent; spacing: 0
                visible: !root.needsPassword

                // Header row
                RowLayout {
                    Layout.fillWidth: true; spacing: 12

                    Rectangle {
                        width: 40; height: 40; radius: 10
                        color:        root.wifiUp ? Qt.rgba(0.49,0.62,0.49,0.15) : Qt.rgba(1,1,1,0.05)
                        border.color: root.wifiUp ? Qt.rgba(0.49,0.62,0.49,0.25) : Qt.rgba(1,1,1,0.08)
                        border.width: 1
                        Behavior on color        { ColorAnimation { duration: 220 } }
                        Behavior on border.color { ColorAnimation { duration: 220 } }
                        Text {
                            anchors.centerIn: parent
                            text: root.signalIcon(root.activeSignal)
                            font.family: "Phosphor-Light"; font.pixelSize: 20
                            color: root.wifiUp ? "#7d9e7d" : Qt.rgba(1,1,1,0.28)
                            Behavior on color { ColorAnimation { duration: 220 } }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text {
                            text: root.wifiUp ? root.activeSSID : (root.wifiEnabled ? "Not connected" : "Wi-Fi off")
                            font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium
                            color: root.wifiUp ? "#e8ede8" : Qt.rgba(1,1,1,0.32)
                            elide: Text.ElideRight; Layout.fillWidth: true
                            Behavior on color { ColorAnimation { duration: 220 } }
                        }
                        Text {
                            visible: !!root.wifiError
                            text: root.wifiError; font.family: "Inter"; font.pixelSize: 10
                            color: Qt.rgba(0.90,0.35,0.35,1)
                        }
                        Text {
                            visible: !root.wifiError && root.wifiUp
                            text: root.activeSignal + "%  ·  " + root.ipAddr
                            font.family: "Inter"; font.pixelSize: 10; color: Qt.rgba(1,1,1,0.28)
                        }
                    }

                    Toggle {
                        on: root.wifiEnabled
                        onToggled: {
                            radioToggleProc.command = ["nmcli","radio","wifi", root.wifiEnabled?"off":"on"]
                            radioToggleProc.running = true
                        }
                    }
                }

                // Signal bar
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 3
                    Layout.topMargin: 8; visible: root.wifiUp
                    Rectangle { anchors.fill: parent; radius: 2; color: Qt.rgba(1,1,1,0.06) }
                    Rectangle {
                        width: parent.width * (root.activeSignal / 100); height: parent.height; radius: 2
                        color: root.signalColor(root.activeSignal)
                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }
                }

                // Bandwidth sparklines
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 52
                    Layout.topMargin: 8; visible: root.wifiUp
                    Rectangle { anchors.fill: parent; radius: 8; color: Qt.rgba(1,1,1,0.03); border.color: Qt.rgba(1,1,1,0.06); border.width: 1 }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10; topMargin: 6; bottomMargin: 6 }
                        spacing: 0
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; spacing: 2
                            RowLayout { spacing: 4
                                Text { text: "↓"; font.family: "Inter"; font.pixelSize: 9; font.weight: Font.Medium; color: Qt.rgba(0.49,0.62,0.49,0.7) }
                                Text { text: root.fmtRate(root.rxRate); font.family: "Inter"; font.pixelSize: 10; font.weight: Font.Medium; color: "#e8ede8" }
                            }
                            Spark { id: rxSpark; Layout.fillWidth: true; Layout.fillHeight: true; pts: root._ordered(root.rxHistory, root._rxHead); peak: root.rxPeak; cr: 0.49; cg: 0.62; cb: 0.49 }
                        }
                        Rectangle { width: 1; Layout.fillHeight: true; Layout.leftMargin: 8; Layout.rightMargin: 8; color: Qt.rgba(1,1,1,0.07) }
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; spacing: 2
                            RowLayout { spacing: 4
                                Text { text: "↑"; font.family: "Inter"; font.pixelSize: 9; font.weight: Font.Medium; color: Qt.rgba(0.49,0.62,0.62,0.7) }
                                Text { text: root.fmtRate(root.txRate); font.family: "Inter"; font.pixelSize: 10; font.weight: Font.Medium; color: "#e8ede8" }
                            }
                            Spark { id: txSpark; Layout.fillWidth: true; Layout.fillHeight: true; pts: root._ordered(root.txHistory, root._txHead); peak: root.txPeak; cr: 0.49; cg: 0.62; cb: 0.62 }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06); Layout.topMargin: 10; Layout.bottomMargin: 8 }

                // Network list
                ListView {
                    id: netList
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true; spacing: 2; visible: root.wifiEnabled
                    model: root.networks
                    delegate: Item {
                        id: netRow
                        required property var modelData
                        width: netList.width; height: 40
                        property bool hov: false
                        property bool isConnecting: root.wifiConnecting === modelData.ssid
                        Rectangle {
                            anchors.fill: parent; radius: 7
                            color: modelData.active ? Qt.rgba(0.49,0.62,0.49,0.12) : netRow.hov ? Qt.rgba(1,1,1,0.05) : "transparent"
                            border.color: modelData.active ? Qt.rgba(0.49,0.62,0.49,0.22) : "transparent"; border.width: 1
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            spacing: 10
                            Text {
                                text: root.signalIcon(modelData.signal); font.family: "Phosphor-Light"; font.pixelSize: 17
                                color: modelData.active ? "#7d9e7d" : modelData.signal >= 60 ? Qt.rgba(1,1,1,0.55) : Qt.rgba(1,1,1,0.28)
                            }
                            ColumnLayout { Layout.fillWidth: true; spacing: 1
                                Text { text: modelData.ssid; font.family: "Inter"; font.pixelSize: 12; font.weight: modelData.active ? Font.Medium : Font.Normal; color: modelData.active ? "#e8ede8" : Qt.rgba(1,1,1,0.70); elide: Text.ElideRight; Layout.fillWidth: true }
                                Item { Layout.fillWidth: true; height: 2; visible: !netRow.isConnecting
                                    Rectangle { anchors.fill: parent; radius: 1; color: Qt.rgba(1,1,1,0.06) }
                                    Rectangle { width: parent.width * Math.min(1, modelData.signal/100); height: parent.height; radius: 1; color: modelData.active ? "#7d9e7d" : Qt.rgba(1,1,1,0.20) }
                                }
                            }
                            Text { visible: modelData.secure && !modelData.active && !netRow.isConnecting; text: root.icoLock; font.family: "Phosphor-Light"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.20) }
                            Item { width: 6; height: 6; visible: netRow.isConnecting
                                Rectangle { anchors.fill: parent; radius: 3; color: "#7d9e7d"
                                    SequentialAnimation on opacity { loops: Animation.Infinite
                                        NumberAnimation { to: 0.2; duration: 600; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                            Item { id: wifiActBtn; width: 26; height: 26; visible: !netRow.isConnecting; property bool hov: false
                                Rectangle { anchors.fill: parent; radius: 13; color: modelData.active ? Qt.rgba(0.85,0.40,0.40, wifiActBtn.hov?0.24:0.14) : Qt.rgba(0.49,0.62,0.49, wifiActBtn.hov?0.22:0.10); Behavior on color { ColorAnimation { duration: 120 } } }
                                Text { anchors.centerIn: parent; text: modelData.active ? root.icoLinkBreak : root.icoLink; font.family: "Phosphor-Light"; font.pixelSize: 14; color: modelData.active ? Qt.rgba(0.90,0.45,0.45,0.90) : "#7d9e7d" }
                                HoverHandler { onHoveredChanged: wifiActBtn.hov = hovered }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (netRow.modelData.active) {
                                            wifiDisconnectProc.command = ["sh","-c","nmcli dev disconnect $(nmcli -t -f device,type dev | awk -F: '/wireless/{print $1}' | head -1)"]
                                            wifiDisconnectProc.running = true
                                        } else { root.tryConnect(netRow.modelData.ssid, netRow.modelData.secure) }
                                    }
                                }
                            }
                        }
                        HoverHandler { onHoveredChanged: netRow.hov = hovered }
                    }
                }
                Text { Layout.alignment: Qt.AlignHCenter; Layout.fillHeight: true; visible: root.wifiEnabled && root.networks.length===0; text: "Scanning…"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.20); verticalAlignment: Text.AlignVCenter }
                Text { Layout.alignment: Qt.AlignHCenter; Layout.fillHeight: true; visible: !root.wifiEnabled; text: "Wi-Fi is disabled"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.20); verticalAlignment: Text.AlignVCenter }
            }

            // Password overlay
            Item {
                anchors.fill: parent; visible: root.needsPassword
                Rectangle { anchors.fill: parent; radius: 14; color: Qt.rgba(0.05,0.07,0.06,0.97); border.color: Qt.rgba(1,1,1,0.08); border.width: 1 }
                ColumnLayout {
                    anchors { fill: parent; margins: 20 }
                    spacing: 14
                    Item { Layout.fillHeight: true }
                    Text { text: root.icoLock; font.family: "Phosphor-Light"; font.pixelSize: 28; color: Qt.rgba(1,1,1,0.35); Layout.alignment: Qt.AlignHCenter }
                    Text { text: root.pendingSSID; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium; color: "#e8ede8"; Layout.alignment: Qt.AlignHCenter; elide: Text.ElideRight; Layout.maximumWidth: parent.width }
                    Item { Layout.fillWidth: true; height: 44
                        Rectangle { anchors.fill: parent; radius: 9; color: Qt.rgba(1,1,1,0.05); border.color: pwItem.activeFocus ? Qt.rgba(0.49,0.62,0.49,0.60) : Qt.rgba(1,1,1,0.10); border.width: 1; Behavior on border.color { ColorAnimation { duration: 160 } } }
                        Row { anchors.centerIn: parent; spacing: 5; visible: root.passwordBuffer.length > 0
                            Repeater { model: Math.min(root.passwordBuffer.length, 28); Rectangle { width: 6; height: 6; radius: 3; color: "#e8ede8" } }
                        }
                        Text { anchors.centerIn: parent; visible: root.passwordBuffer.length===0; text: "Password"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.22) }
                        Item { id: pwItem; anchors.fill: parent; focus: true
                            Keys.onPressed: function(ev) {
                                if (ev.key === Qt.Key_Escape)               { root.needsPassword=false; root.passwordBuffer=""; ev.accepted=true }
                                else if (ev.key===Qt.Key_Return||ev.key===Qt.Key_Enter) { root.connectWithPassword(); ev.accepted=true }
                                else if (ev.key===Qt.Key_Backspace)         { root.passwordBuffer=(ev.modifiers&Qt.ControlModifier)?"":root.passwordBuffer.slice(0,-1); ev.accepted=true }
                                else if (ev.text&&ev.text.length>0)         { root.passwordBuffer+=ev.text; ev.accepted=true }
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: pwItem.forceActiveFocus() }
                    }
                    RowLayout { Layout.fillWidth: true; spacing: 10
                        Item { Layout.fillWidth: true; height: 36; property bool hov: false
                            Rectangle { anchors.fill: parent; radius: 8; color: parent.hov?Qt.rgba(1,1,1,0.09):Qt.rgba(1,1,1,0.05); border.color: Qt.rgba(1,1,1,0.09); border.width: 1 }
                            Text { anchors.centerIn: parent; text: "Cancel"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.55) }
                            HoverHandler { onHoveredChanged: parent.hov = hovered }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.needsPassword=false; root.passwordBuffer=""; root.pendingSSID="" } }
                        }
                        Item { Layout.fillWidth: true; height: 36; property bool hov: false; property bool canGo: root.passwordBuffer.length>=1
                            Rectangle { anchors.fill: parent; radius: 8; color: parent.canGo?(parent.hov?Qt.rgba(0.56,0.73,0.56,1):"#7d9e7d"):Qt.rgba(0.49,0.62,0.49,0.18); Behavior on color { ColorAnimation { duration: 140 } } }
                            Text { anchors.centerIn: parent; text: "Connect"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Medium; color: parent.canGo?"#0d0f0e":Qt.rgba(1,1,1,0.25) }
                            HoverHandler { onHoveredChanged: parent.hov = hovered }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if(parent.canGo) root.connectWithPassword() }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
                onVisibleChanged: if (visible) Qt.callLater(function() { pwItem.forceActiveFocus() })
            }
        }

        // ── Divider ───────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true; height: 1
            color: Qt.rgba(1,1,1,0.08)
            Layout.topMargin: 10; Layout.bottomMargin: 10
        }

        // ══ Bluetooth half ════════════════════════════════════════════════
        ColumnLayout {
Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1
            spacing: 0

            // Header
            RowLayout {
                Layout.fillWidth: true; spacing: 12
                Rectangle {
                    width: 40; height: 40; radius: 10
                    color:        root.btEnabled ? Qt.rgba(0.40,0.55,0.85,0.13) : Qt.rgba(1,1,1,0.05)
                    border.color: root.btEnabled ? Qt.rgba(0.40,0.55,0.85,0.22) : Qt.rgba(1,1,1,0.08)
                    border.width: 1
                    Behavior on color        { ColorAnimation { duration: 220 } }
                    Behavior on border.color { ColorAnimation { duration: 220 } }
                    Text { anchors.centerIn: parent; text: root.icoBt; font.family: "Phosphor-Light"; font.pixelSize: 20; color: root.btEnabled ? "#7da0c4" : Qt.rgba(1,1,1,0.28); Behavior on color { ColorAnimation { duration: 220 } } }
                }
                ColumnLayout { Layout.fillWidth: true; spacing: 2
                    Text { text: "Bluetooth"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium; color: root.btEnabled ? "#e8ede8" : Qt.rgba(1,1,1,0.30); Behavior on color { ColorAnimation { duration: 220 } } }
                    Text { visible: !!root.btError; text: root.btError; font.family: "Inter"; font.pixelSize: 10; color: Qt.rgba(0.90,0.35,0.35,1) }
                    Text { visible: !root.btError && root.btEnabled
                        text: root.discovering ? "Scanning for devices…" : root.btDevices.filter(function(d){ return d.connected }).length + " connected"
                        font.family: "Inter"; font.pixelSize: 10; color: Qt.rgba(1,1,1,0.28)
                    }
                }
                // Scan btn
                Item { width: 32; height: 32; visible: root.btEnabled; property bool hov: false
                    Rectangle { anchors.fill: parent; radius: 8; color: root.discovering ? Qt.rgba(0.40,0.55,0.85,0.22) : parent.parent.hov ? Qt.rgba(1,1,1,0.08) : Qt.rgba(1,1,1,0.04); border.color: root.discovering ? Qt.rgba(0.40,0.55,0.85,0.35) : Qt.rgba(1,1,1,0.08); border.width: 1 }
                    Text { anchors.centerIn: parent; text: root.icoSearch; font.family: "Phosphor-Light"; font.pixelSize: 16; color: root.discovering ? "#7da0c4" : Qt.rgba(1,1,1,0.40)
                        RotationAnimator { target: parent; running: root.discovering; from: 0; to: 360; duration: 2000; loops: Animation.Infinite }
                    }
                    HoverHandler { onHoveredChanged: parent.hov = hovered }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            var action = root.discovering ? "scan off" : "scan on"
                            btScanProc.command = ["sh","-c","echo -e '"+action+"\n' | bluetoothctl"]
                            btScanProc.running = true
                        }
                    }
                }
                Toggle {
                    on: root.btEnabled
                    onToggled: {
                        var cmd = root.btEnabled ? "power off" : "power on"
                        btPowerProc.command = ["sh","-c","echo -e '"+cmd+"\n' | bluetoothctl"]
                        btPowerProc.running = true
                    }
                }
            }


            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06); Layout.topMargin: 10; Layout.bottomMargin: 8 }

            ListView {
                id: devList
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 2; visible: root.btEnabled
                model: root.btDevices
                delegate: Item {
                    id: devRow
                    required property var modelData
                    width: devList.width; height: 44
                    property bool hov: false
                    property bool isWorking: root.btConnecting === modelData.mac
                    Rectangle {
                        anchors.fill: parent; radius: 7
                        color: modelData.connected ? Qt.rgba(0.40,0.55,0.85,0.10) : devRow.hov ? Qt.rgba(1,1,1,0.04) : "transparent"
                        border.color: modelData.connected ? Qt.rgba(0.40,0.55,0.85,0.18) : "transparent"; border.width: 1
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 10
                        Text { text: root.btDeviceIcon(devRow.modelData); font.family: "Phosphor-Light"; font.pixelSize: 19; color: modelData.connected ? "#7da0c4" : modelData.paired ? Qt.rgba(0.50,0.65,0.90,0.50) : Qt.rgba(1,1,1,0.25); Behavior on color { ColorAnimation { duration: 120 } } }
                        ColumnLayout { Layout.fillWidth: true; spacing: 1
                            Text { text: modelData.name; font.family: "Inter"; font.pixelSize: 12; font.weight: modelData.connected ? Font.Medium : Font.Normal; color: modelData.connected ? "#e8ede8" : Qt.rgba(1,1,1,0.68); elide: Text.ElideRight; Layout.fillWidth: true }
                            RowLayout { spacing: 6
                                Item { width: 5; height: 5; visible: devRow.isWorking
                                    Rectangle { anchors.fill: parent; radius: 3; color: "#7da0c4"
                                        SequentialAnimation on opacity { loops: Animation.Infinite
                                            NumberAnimation { to: 0.2; duration: 500; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                                        }
                                    }
                                }
                                Text {
                                    text: devRow.isWorking ? "Working…" : modelData.connected ? "Connected" : modelData.paired ? "Paired · tap to connect" : "Not paired"
                                    font.family: "Inter"; font.pixelSize: 10
                                    color: modelData.connected ? "#7da0c4" : devRow.isWorking ? Qt.rgba(0.40,0.55,0.85,0.70) : Qt.rgba(1,1,1,0.22)
                                }
                            }
                        }
                        Item { id: btActBtn; width: 28; height: 28; property bool hov: false
                            Rectangle { anchors.fill: parent; radius: 14; color: devRow.isWorking ? Qt.rgba(0.40,0.55,0.85,0.12) : modelData.connected ? Qt.rgba(0.85,0.40,0.40, btActBtn.hov?0.24:0.14) : Qt.rgba(0.40,0.55,0.85, btActBtn.hov?0.24:0.10); Behavior on color { ColorAnimation { duration: 120 } } }
                            Text { anchors.centerIn: parent; text: modelData.connected ? root.icoLinkBreak : root.icoLink; font.family: "Phosphor-Light"; font.pixelSize: 14; color: modelData.connected ? Qt.rgba(0.90,0.45,0.45,0.90) : "#7da0c4"; visible: !devRow.isWorking }
                            HoverHandler { onHoveredChanged: btActBtn.hov = hovered }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (devRow.isWorking) return
                                    if (devRow.modelData.connected) root.btDisconnect(devRow.modelData.mac)
                                    else root.btConnect(devRow.modelData.mac, devRow.modelData.paired)
                                }
                            }
                        }
                    }
                    HoverHandler { onHoveredChanged: devRow.hov = hovered }
                }
            }
            Text { Layout.alignment: Qt.AlignHCenter; Layout.fillHeight: true; visible: root.btEnabled && root.btDevices.length===0; text: root.discovering?"Scanning…":"No devices found"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.20); verticalAlignment: Text.AlignVCenter }
            Text { Layout.alignment: Qt.AlignHCenter; Layout.fillHeight: true; visible: !root.btEnabled; text: "Bluetooth is disabled"; font.family: "Inter"; font.pixelSize: 12; color: Qt.rgba(1,1,1,0.20); verticalAlignment: Text.AlignVCenter }
        }
    }

}
