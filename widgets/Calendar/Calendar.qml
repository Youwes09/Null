import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // --- CONFIGURATION ---
    readonly property var calendars: [
        { name: "Agenda", color: "#7d9e7d", url: "https://calendar.google.com/calendar/ical/c_e3bbfa1e08251e4e74e655619a2faeeef2b10682f3d34209ec65fc7599e24340%40group.calendar.google.com/private-a3e5a02055e98aa0b9f0d89355869bc2/basic.ics" },
        // { name: "NHS",    color: "#b07db8", url: "https://calendar.google.com/calendar/ical/c_4900b58e8c45daf03e201d75580db8c402982554a1f776bde74f57dac9b79f71%40group.calendar.google.com/public/basic.ics" }
    ]
    readonly property var urgentKeywords: ["exam", "test", "quiz", "due", "deadline", "final", "midterm"]
    // ---------------------

    property var allEvents:      []
    property int _eventsVersion: 0
    property var notifiedEvents: ({})
    property int displayYear:    new Date().getFullYear()
    property int displayMonth:   new Date().getMonth()
    property int selectedDay:    new Date().getDate()

    readonly property int today:      new Date().getDate()
    readonly property int todayMonth: new Date().getMonth()
    readonly property int todayYear:  new Date().getFullYear()
    readonly property int firstDay:   new Date(displayYear, displayMonth, 1).getDay()
    readonly property int daysInMon:  new Date(displayYear, displayMonth + 1, 0).getDate()
    readonly property int totalCells: firstDay + daysInMon
    readonly property int numRows:    Math.ceil(totalCells / 7)

    readonly property var selectedEvents: {
        var _v = _eventsVersion
        var result = []
        var sel = new Date(displayYear, displayMonth, selectedDay)
        sel.setHours(0,0,0,0)
        for (var i = 0; i < allEvents.length; i++) {
            var ev = allEvents[i]
            var s = new Date(ev.start); s.setHours(0,0,0,0)
            var e = new Date(ev.end);   e.setHours(0,0,0,0)
            var inRange = isAllDay(ev.start) ? (sel >= s && sel < e) : (sel >= s && sel <= e)
            if (inRange) result.push(ev)
        }
        result.sort(function(a,b) { return new Date(a.start) - new Date(b.start) })
        return result
    }

    readonly property var monthEvents: {
        var _v = _eventsVersion
        var map = {}

        // Mirror the same day-by-day logic used by selectedEvents so that
        // the calendar grid and the agenda panel are always in sync.
        for (var d = 1; d <= daysInMon; d++) {
            var dayDate = new Date(displayYear, displayMonth, d)
            dayDate.setHours(0,0,0,0)

            for (var i = 0; i < allEvents.length; i++) {
                var ev = allEvents[i]
                var s = new Date(ev.start); s.setHours(0,0,0,0)
                var e = new Date(ev.end);   e.setHours(0,0,0,0)

                // All-day events: end date is exclusive (iCal convention).
                // Timed events: end date is inclusive (same as selectedEvents).
                var inRange = isAllDay(ev.start) ?
                              (dayDate >= s && dayDate < e) :
                              (dayDate >= s && dayDate <= e)

                if (inRange) {
                    if (!map[d]) map[d] = []
                    if (map[d].length < 2) map[d].push(ev)
                }
            }
        }
        return map
    }

    function isUrgent(title) {
        var t = title.toLowerCase()
        for (var i = 0; i < urgentKeywords.length; i++)
            if (t.indexOf(urgentKeywords[i]) !== -1) return true
        return false
    }

    function checkNotifications() {
        var now = new Date()
        for (var i = 0; i < allEvents.length; i++) {
            var ev = allEvents[i]
            if (isAllDay(ev.start)) continue
            var start  = new Date(ev.start)
            var diff   = (start - now) / 60000
            var urgent = isUrgent(ev.title)
            var body   = ev.title + (ev.location ? "\n📍 " + ev.location : "")

            // 15 minute warning — normal unless urgent keyword
            if (diff > 14 && diff <= 15) {
                var k15 = ev.title + ev.start + "_15"
                if (!root.notifiedEvents[k15]) {
                    var n = root.notifiedEvents; n[k15] = true; root.notifiedEvents = n
                    notifyQueue.push({
                        urgency: urgent ? "critical" : "normal",
                        icon:    urgent ? "dialog-warning" : "calendar",
                        summary: ev.calendarName + " · in 15 minutes",
                        body:    body,
                        timeout: 12000
                    })
                    notifyQueue.flush()
                }
            }

            // 5 minute warning — always critical
            if (diff > 4 && diff <= 5) {
                var k5 = ev.title + ev.start + "_5"
                if (!root.notifiedEvents[k5]) {
                    var n2 = root.notifiedEvents; n2[k5] = true; root.notifiedEvents = n2
                    notifyQueue.push({
                        urgency: "critical",
                        icon:    urgent ? "dialog-warning" : "calendar",
                        summary: ev.calendarName + " · in 5 minutes" + (urgent ? " ⚠️" : ""),
                        body:    body,
                        timeout: 0
                    })
                    notifyQueue.flush()
                }
            }
        }
    }

    function parseIcal(text, calName, calColor) {
        var events = []
        var blocks = text.split("BEGIN:VEVENT")
        for (var i = 1; i < blocks.length; i++) {
            var block = blocks[i]
            var title="", start="", end="", desc="", loc=""
            var lines = block.replace(/\r\n[ \t]/g,"").split(/\r\n|\n/)
            for (var j = 0; j < lines.length; j++) {
                var l = lines[j]
                if      (l.indexOf("SUMMARY:")     === 0) title = l.substring(8).trim()
                else if (l.indexOf("DTSTART")      === 0) start = parseIcalDate(l.split(":").slice(1).join(":").trim())
                else if (l.indexOf("DTEND")        === 0) end   = parseIcalDate(l.split(":").slice(1).join(":").trim())
                else if (l.indexOf("DESCRIPTION:") === 0) desc  = l.substring(12).replace(/\\n/g," ").replace(/\\,/g,",").trim()
                else if (l.indexOf("LOCATION:")    === 0) loc   = l.substring(9).trim()
            }
            if (title && start)
                events.push({ title:title, start:start, end:end||start, description:desc, location:loc, calendarName:calName, calendarColor:calColor })
        }
        return events
    }

    function parseIcalDate(val) {
        if (/^\d{8}$/.test(val))
            return new Date(+val.substring(0,4), +val.substring(4,6)-1, +val.substring(6,8)).toISOString()
        if (/^\d{8}T\d{6}/.test(val)) {
            var y=+val.substring(0,4), mo=+val.substring(4,6)-1, d=+val.substring(6,8)
            var h=+val.substring(9,11), mi=+val.substring(11,13), s=+val.substring(13,15)
            return val.indexOf("Z")!==-1 ? new Date(Date.UTC(y,mo,d,h,mi,s)).toISOString() : new Date(y,mo,d,h,mi,s).toISOString()
        }
        return val
    }

    function fetchAll() {
        allEvents = []
        _eventsVersion = 0
        for (var i = 0; i < calendars.length; i++) fetchCalendar(calendars[i])
    }

    function fetchCalendar(cal) {
        var req = new XMLHttpRequest()
        req.open("GET", cal.url)
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE) return
            if (req.status === 200) {
                allEvents = allEvents.concat(parseIcal(req.responseText, cal.name, cal.color))
                root._eventsVersion += 1
            } else {
                console.warn("iCal error:", req.status, cal.url)
            }
        }
        req.send()
    }

    function monthName(m) {
        return ["January","February","March","April","May","June",
                "July","August","September","October","November","December"][m]
    }

    function formatTime(iso) {
        var d = new Date(iso); if (isNaN(d)) return ""
        var h=d.getHours(), mi=d.getMinutes(), ap=h>=12?"pm":"am"
        h = h%12||12
        return h+":"+(mi<10?"0":"")+mi+ap
    }

    function isAllDay(iso) {
        var d = new Date(iso)
        return d.getHours()===0 && d.getMinutes()===0 && d.getSeconds()===0
    }

    Component.onCompleted: fetchAll()
    Timer { interval: 120000; running: true; repeat: true; onTriggered: root.fetchAll() }
    Timer { interval: 60000;  running: true; repeat: true; onTriggered: root.checkNotifications() }

    // ── Notification queue — fires notify-send one at a time ────────────────
    QtObject {
        id: notifyQueue
        property var pending: []
        property bool busy:   false

        function push(n) { pending.push(n) }

        function flush() {
            if (busy || pending.length === 0) return
            busy = true
            var n = pending.shift()
            notifyProc.command = [
                "notify-send",
                "-u", n.urgency,
                "-i", n.icon,
                "-t", String(n.timeout),
                n.summary,
                n.body
            ]
            notifyProc.running = true
        }
    }

    Process {
        id: gcProc
        command: ["helium", "--profile-directory=Profile 1", "https://calendar.google.com"]
    }

    Process {
        id: notifyProc
        onRunningChanged: if (!running) { notifyQueue.busy = false; notifyQueue.flush() }
    }

    // ── UI ──────────────────────────────────────────────────────────────────
    RowLayout {
        anchors.fill: parent
        anchors.margins: Services.Theme.spacingMd
        spacing: Services.Theme.spacingMd

        // ── Left: calendar ──────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillHeight: true
            Layout.fillWidth:  true
            Layout.preferredWidth: root.width * 0.64
            spacing: 6

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 20; height: 20; radius: Services.Theme.radiusSm
                    color: ph.containsMouse ? Services.Theme.accentGlow : "transparent"
                    border.color: ph.containsMouse ? Services.Theme.accent : "transparent"
                    border.width: 1
                    PhosphorIcon { anchors.centerIn: parent; icon: "\uE014"; size: 10; clr: Services.Theme.textMuted }
                    MouseArea {
                        id: ph; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.displayMonth===0) { root.displayMonth=11; root.displayYear-- }
                            else root.displayMonth--
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.monthName(root.displayMonth) + "  " + root.displayYear
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 11; font.weight: 600
                    color: Services.Theme.text
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle {
                    width: 20; height: 20; radius: Services.Theme.radiusSm
                    color: nh.containsMouse ? Services.Theme.accentGlow : "transparent"
                    border.color: nh.containsMouse ? Services.Theme.accent : "transparent"
                    border.width: 1
                    PhosphorIcon { anchors.centerIn: parent; icon: "\uE016"; size: 10; clr: Services.Theme.textMuted }
                    MouseArea {
                        id: nh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.displayMonth===11) { root.displayMonth=0; root.displayYear++ }
                            else root.displayMonth++
                        }
                    }
                }

                Rectangle {
                    width: 20; height: 20; radius: Services.Theme.radiusSm
                    color: rh.containsMouse ? Services.Theme.accentGlow : "transparent"
                    border.color: rh.containsMouse ? Services.Theme.accent : "transparent"
                    border.width: 1
                    PhosphorIcon { anchors.centerIn: parent; icon: "\uE096"; size: 10; clr: Services.Theme.textMuted }
                    MouseArea {
                        id: rh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.fetchAll()
                    }
                }

                Rectangle {
                    width: 20; height: 20; radius: Services.Theme.radiusSm
                    color: gch.containsMouse ? Services.Theme.accentGlow : "transparent"
                    border.color: gch.containsMouse ? Services.Theme.accent : "transparent"
                    border.width: 1
                    PhosphorIcon { anchors.centerIn: parent; icon: "\uE712"; size: 10; clr: Services.Theme.textMuted }
                    MouseArea {
                        id: gch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: gcProc.running = true
                    }
                }
            }

            Item {
                id: gridArea
                Layout.fillWidth:  true
                Layout.fillHeight: true

                property real headerH: 18
                property real cw: width > 0 ? width / 7 : 0
                property real ch: (height > 0 && root.numRows > 0) ? (height - headerH) / root.numRows : 0

                Repeater {
                    model: 6
                    delegate: Rectangle {
                        x: (index + 1) * gridArea.cw; y: 0
                        width: 1; height: gridArea.height
                        color: Services.Theme.glassBorder
                    }
                }

                Repeater {
                    model: root.numRows + 1
                    delegate: Rectangle {
                        x: 0; y: gridArea.headerH + index * gridArea.ch
                        width: gridArea.width; height: 1
                        color: Services.Theme.glassBorder
                    }
                }

                Repeater {
                    model: ["SU","MO","TU","WE","TH","FR","SA"]
                    delegate: Text {
                        x: index * gridArea.cw; y: 0
                        width: gridArea.cw; height: gridArea.headerH
                        text: modelData
                        font.family: Services.Theme.fontFamily
                        font.pixelSize: 8; font.weight: 700; font.letterSpacing: 0.8
                        color: Services.Theme.textMuted
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment:   Text.AlignVCenter
                    }
                }

                Repeater {
                    model: root.totalCells
                    delegate: Item {
                        required property int index
                        property int  col:     index % 7
                        property int  row:     Math.floor(index / 7)
                        property int  dayNum:  Math.max(0, index - root.firstDay + 1)
                        property bool valid:   index >= root.firstDay
                        property bool isToday: valid && dayNum > 0 && dayNum === root.today && root.displayMonth === root.todayMonth && root.displayYear === root.todayYear
                        property bool isSel:   valid && dayNum > 0 && dayNum === root.selectedDay
                        property var  evs:     (valid && dayNum > 0) ? (root.monthEvents[dayNum] || []) : []

                        x: col * gridArea.cw
                        y: gridArea.headerH + row * gridArea.ch
                        width: gridArea.cw; height: gridArea.ch
                        visible: valid

                        Rectangle {
                            anchors.fill: parent
                            color: dh.containsMouse && !isSel && !isToday ? Qt.rgba(1,1,1,0.025) : "transparent"
                        }

                        Rectangle {
                            id: pill
                            x: 4; y: 4
                            width:  numLabel.implicitWidth + 8
                            height: numLabel.implicitHeight + 5
                            radius: 4
                            color:  isToday ? Services.Theme.accent
                                  : isSel   ? Services.Theme.accentGlow
                                  : "transparent"
                            border.color: isSel && !isToday ? Services.Theme.accent : "transparent"
                            border.width: 1
                        }

                        Text {
                            id: numLabel
                            x: 8; y: 6
                            text: dayNum
                            font.family:    Services.Theme.fontFamily
                            font.pixelSize: 10
                            font.weight:    isToday || isSel ? 600 : 400
                            color: isToday ? Services.Theme.bg
                                 : isSel   ? Services.Theme.accent
                                 : Services.Theme.text
                            z: 1
                        }

                        Column {
                            x: 3
                            y: numLabel.y + numLabel.implicitHeight + 4
                            width: parent.width - 6
                            spacing: 2
                            clip: true

                            Repeater {
                                model: evs.length > 2 ? evs.slice(0, 1) : evs
                                delegate: Rectangle {
                                    required property var modelData
                                    width: parent.width; height: 11; radius: 3
                                    color: modelData && modelData.calendarColor ? Qt.rgba(
                                        parseInt(modelData.calendarColor.substring(1,3),16)/255,
                                        parseInt(modelData.calendarColor.substring(3,5),16)/255,
                                        parseInt(modelData.calendarColor.substring(5,7),16)/255,
                                        0.35
                                    ) : Qt.rgba(1,1,1,0.1)
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left; anchors.right: parent.right
                                        anchors.leftMargin: 4; anchors.rightMargin: 2
                                        text: modelData ? (isAllDay(modelData.start)
                                              ? modelData.title
                                              : formatTime(modelData.start) + " " + modelData.title) : ""
                                        font.family: Services.Theme.fontFamily
                                        font.pixelSize: 8; color: Services.Theme.text
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            Text {
                                visible: evs.length > 2
                                text: "+" + evs.length + " more"
                                font.family: Services.Theme.fontFamily
                                font.pixelSize: 8; color: Services.Theme.textMuted
                                leftPadding: 2
                            }
                        }

                        MouseArea {
                            id: dh; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedDay = dayNum
                        }
                    }
                }
            }

            Row {
                Layout.fillWidth: true
                spacing: Services.Theme.spacingSm
                Repeater {
                    model: root.calendars
                    delegate: Row {
                        spacing: 4
                        Rectangle {
                            width: 5; height: 5; radius: 2.5
                            color: modelData.color
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: modelData.name
                            font.family: Services.Theme.fontFamily
                            font.pixelSize: 8; color: Services.Theme.textMuted
                        }
                    }
                }
            }
        }

        Rectangle { Layout.fillHeight: true; width: 1; color: Services.Theme.glassBorder }

        // ── Right: agenda ───────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillHeight: true
            Layout.fillWidth:  true
            Layout.preferredWidth: root.width * 0.32
            spacing: Services.Theme.spacingXs

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "AGENDA"
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 9; font.weight: 700; font.letterSpacing: 1.6
                    color: Services.Theme.accent
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: new Date(root.displayYear, root.displayMonth, root.selectedDay)
                          .toLocaleDateString(Qt.locale(), "ddd, MMM d")
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 11; font.weight: 600
                    color: Services.Theme.text
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.glassBorder }

            Item {
                Layout.fillWidth: true; Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: "No events"
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 10
                    color: Services.Theme.textMuted; opacity: 0.4
                    visible: root.selectedEvents.length === 0
                }

                Flickable {
                    anchors.fill: parent
                    contentHeight: evCol.implicitHeight
                    clip: true
                    visible: root.selectedEvents.length > 0

                    ColumnLayout {
                        id: evCol
                        width: parent.width
                        spacing: Services.Theme.spacingXs

                        Repeater {
                            model: root.selectedEvents
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: evInner.implicitHeight + 12
                                radius: Services.Theme.radiusSm
                                color: Qt.rgba(1,1,1,0.04)
                                border.color: Services.Theme.glassBorder
                                border.width: 1

                                Rectangle {
                                    width: 3; height: parent.height - 8
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                    radius: 1.5
                                    color: modelData && modelData.calendarColor ? modelData.calendarColor : Services.Theme.accent
                                }

                                ColumnLayout {
                                    id: evInner
                                    anchors {
                                        left: parent.left; right: parent.right
                                        verticalCenter: parent.verticalCenter
                                        leftMargin: 10; rightMargin: Services.Theme.spacingSm
                                    }
                                    spacing: 2

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.title
                                        font.family: Services.Theme.fontFamily
                                        font.pixelSize: 11; font.weight: 500
                                        color: Services.Theme.text; elide: Text.ElideRight
                                    }

                                    Text {
                                        text: root.isAllDay(modelData.start)
                                              ? "All day · " + modelData.calendarName
                                              : root.formatTime(modelData.start) + " · " + modelData.calendarName
                                        font.family: Services.Theme.fontFamily
                                        font.pixelSize: 9; color: modelData.calendarColor
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.location
                                        font.family: Services.Theme.fontFamily
                                        font.pixelSize: 9; color: Services.Theme.textMuted
                                        elide: Text.ElideRight
                                        visible: modelData.location !== ""
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
