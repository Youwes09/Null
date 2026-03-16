import QtQuick
import QtQuick.Layouts
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    readonly property string username: "Shozikan"

    // ── State ─────────────────────────────────────────────────────────────
    property var    activity:     []   // all items from overview (posts + comments)
    property var    userInfo:     ({})
    property bool   loading:      true
    property string error:        ""
    property string hoveredKey:   ""
    property int    hoveredCount: 0
    property bool   hoveredAny:   false
    property var    heatmap:      ({})

    // ── Derived ───────────────────────────────────────────────────────────
    readonly property int totalActivity: activity.length

    // Top subreddits by total activity count
    readonly property var topSubs: {
        var map = {}
        for (var i = 0; i < root.activity.length; i++) {
            var s = root.activity[i].subreddit
            if (!s) continue
            map[s] = (map[s] || 0) + 1
        }
        var arr = [], keys = Object.keys(map)
        for (var j = 0; j < keys.length; j++)
            arr.push({ name: keys[j], count: map[keys[j]] })
        arr.sort(function(a,b) { return b.count - a.count })
        return arr.slice(0, 5)
    }
    readonly property int topSubMax: topSubs.length > 0 ? topSubs[0].count : 1

    readonly property var topPosts: {
        var posts = root.activity.filter(function(i) { return i.kind === "t3" })
        posts.sort(function(a,b) { return b.score - a.score })
        return posts.slice(0, 3)
    }

    // ── Heatmap geometry ──────────────────────────────────────────────────
    readonly property int cellGap:      2
    readonly property int dowWidth:     22
    readonly property int moLabelH:     14
    readonly property int heatSectionH: Math.max(76, Math.min(115, root.height * 0.26))

    // Fit cell size to BOTH axes so grid fills width and height
    readonly property int cellFromH:    Math.max(8, Math.floor((heatSectionH - moLabelH - 2 - cellGap * 6) / 7))
    // Available width for cells (card width minus margins and day-label column)
    readonly property int availW:    Math.max(1, root.width - 2 * Services.Theme.spacingMd - dowWidth)
    // Cell size driven purely by height so rows stay proportional
    readonly property int cellSize:  cellFromH
    readonly property int stride:    cellSize + cellGap
    readonly property int heatH:     7 * stride - cellGap
    // How many weeks fit — go back as many years as needed to fill the width
    readonly property int weeksNeeded: Math.max(52, Math.ceil((availW + cellGap) / stride))

    readonly property var grid: {
        var today    = new Date(); today.setHours(0,0,0,0)
        var endDay   = new Date(today)
        endDay.setDate(today.getDate() + (6 - today.getDay()))
        var startDay = new Date(endDay)
        startDay.setDate(endDay.getDate() - root.weeksNeeded * 7 + 1)
        var tKey = todayKey()
        var days = [], cur = new Date(startDay)
        while (cur <= endDay) {
            var key = cur.getFullYear() + "-"
                    + String(cur.getMonth()+1).padStart(2,"0") + "-"
                    + String(cur.getDate()).padStart(2,"0")
            days.push({ key: key, count: root.heatmap[key] || 0,
                        isFuture: cur > today, isToday: key === tKey })
            cur.setDate(cur.getDate() + 1)
        }
        return days
    }
    readonly property int totalWeeks: Math.ceil(grid.length / 7)

    readonly property var monthLabels: {
        var labels = [], lastMonth = -1
        for (var i = 0; i < root.grid.length; i++) {
            var mo = parseInt(root.grid[i].key.split("-")[1])
            var wk = Math.floor(i / 7)
            if (mo !== lastMonth) { labels.push({ month: mo, week: wk }); lastMonth = mo }
        }
        return labels
    }

    // ── Helpers ───────────────────────────────────────────────────────────
    function todayKey() {
        var d = new Date()
        return d.getFullYear() + "-"
             + String(d.getMonth()+1).padStart(2,"0") + "-"
             + String(d.getDate()).padStart(2,"0")
    }

    function cellColor(count, isFuture) {
        if (isFuture) return Qt.rgba(1,1,1,0.03)
        if (count === 0) return Qt.rgba(1,1,1,0.07)
        if (count === 1) return Qt.rgba(0.28,0.52,0.28,0.55)
        if (count === 2) return Qt.rgba(0.35,0.63,0.35,0.70)
        if (count <= 4)  return Qt.rgba(0.43,0.73,0.43,0.85)
        return Services.Theme.accent
    }

    function formatNum(n) {
        return n >= 1000 ? (n / 1000).toFixed(1) + "k" : String(n)
    }

    function accountAge(created) {
        if (!created) return ""
        var days = Math.floor((Date.now() - created * 1000) / 86400000)
        var y = Math.floor(days / 365), m = Math.floor((days % 365) / 30)
        return y > 0 ? y + "y " + m + "m" : m + "m"
    }

    // ── Fetch ─────────────────────────────────────────────────────────────
    Component.onCompleted: fetchAll()
    // Data fetched once per run on component init

    function fetchAll() {
        root.loading = true; root.error = ""
        // Fetch user info and overview in parallel
        fetchUser()
        fetchOverview(null, [])
    }

    property bool userDone:     false
    property bool overviewDone: false

    function checkDone() {
        if (root.userDone && root.overviewDone) root.loading = false
    }

    function fetchUser() {
        root.userDone = false
        var req = new XMLHttpRequest()
        req.open("GET", "https://www.reddit.com/user/" + root.username + "/about.json")
        req.setRequestHeader("User-Agent", "null-qs/1.0")
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE) return
            if (req.status === 200) {
                try {
                    var d = JSON.parse(req.responseText).data
                    root.userInfo = {
                        name:    d.name,
                        karma:   (d.link_karma || 0) + (d.comment_karma || 0),
                        iconUrl: (d.icon_img || "").split("?")[0],
                        created: d.created_utc
                    }
                } catch(e) {}
            } else if (req.status === 0) {
                root.error = "Network unavailable"
            } else {
                root.error = "HTTP " + req.status
            }
            root.userDone = true
            checkDone()
        }
        req.send()
    }

    function fetchOverview(after, acc) {
        root.overviewDone = false
        var url = "https://www.reddit.com/user/" + root.username
                + "/overview.json?limit=100&raw_json=1&t=year"
        if (after) url += "&after=" + after

        var req = new XMLHttpRequest()
        req.open("GET", url)
        req.setRequestHeader("User-Agent", "null-qs/1.0")
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE) return
            if (req.status === 0) {
                root.error = "Network unavailable"
                root.overviewDone = true; checkDone(); return
            }
            if (req.status === 200) {
                try {
                    var data  = JSON.parse(req.responseText).data
                    var items = data.children || []
                    for (var i = 0; i < items.length; i++) {
                        var item = items[i].data
                        item.kind = items[i].kind   // "t1"=comment, "t3"=post
                        acc.push(item)
                    }
                    // Paginate up to 500 items for good heatmap coverage
                    if (data.after && acc.length < 500) {
                        fetchOverview(data.after, acc)
                        return
                    }
                } catch(e) {
                    root.error = "Parse error"
                    root.overviewDone = true; checkDone(); return
                }
            }

            root.activity = acc

            // Build heatmap from all activity
            var map = {}
            for (var j = 0; j < acc.length; j++) {
                var dt  = new Date(acc[j].created_utc * 1000)
                var key = dt.getFullYear() + "-"
                        + String(dt.getMonth()+1).padStart(2,"0") + "-"
                        + String(dt.getDate()).padStart(2,"0")
                map[key] = (map[key] || 0) + 1
            }
            root.heatmap = map
            root.overviewDone = true
            checkDone()
        }
        req.send()
    }

    // ── Loading / error overlay ───────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        radius: Services.Theme.radiusMd
        color: Qt.rgba(0.05, 0.06, 0.055, 0.94)
        visible: root.loading || root.error !== ""
        z: 10

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10

            Item {
                visible: root.loading
                Layout.alignment: Qt.AlignHCenter
                width: 32; height: 32

                // Track ring
                Rectangle {
                    anchors.fill: parent; radius: 16
                    color: "transparent"
                    border.color: Qt.rgba(0.49,0.62,0.49,0.18); border.width: 3
                }
                // Spinning arc segment (two overlapping rects masked to a quadrant)
                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: "transparent"
                    border.color: Services.Theme.accent; border.width: 3
                    // Mask out 3/4 of the border so only a quarter-arc shows
                    layer.enabled: true
                    Rectangle {
                        x: 0; y: 0; width: 16; height: 32
                        color: Qt.rgba(0.05,0.06,0.055,1)
                    }
                    Rectangle {
                        x: 0; y: 16; width: 32; height: 16
                        color: Qt.rgba(0.05,0.06,0.055,1)
                    }
                    RotationAnimator on rotation {
                        from: 0; to: 360; duration: 900
                        loops: Animation.Infinite; running: root.loading
                        easing.type: Easing.Linear
                    }
                }
            }

            PhosphorIcon {
                visible: root.error !== ""
                Layout.alignment: Qt.AlignHCenter
                icon: "\uE4E0"; size: 26; clr: Qt.rgba(1,0.45,0.45,0.7)
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.loading ? "Fetching Reddit data…" : root.error
                font.family: Services.Theme.fontFamily; font.pixelSize: 11
                color: root.error !== "" ? Qt.rgba(1,0.55,0.55,0.9) : Services.Theme.textMuted
            }

            Rectangle {
                visible: root.error !== ""
                Layout.alignment: Qt.AlignHCenter
                height: 26; radius: 6; width: retryLbl.implicitWidth + 18
                color: retryHov.containsMouse ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.05)
                border.color: Services.Theme.accent; border.width: 1
                Text {
                    id: retryLbl; anchors.centerIn: parent
                    text: "Retry"
                    font.family: Services.Theme.fontFamily; font.pixelSize: 10
                    color: Services.Theme.accent
                }
                MouseArea {
                    id: retryHov; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.fetchAll()
                }
            }
        }
    }

    // ── Main layout ───────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         Services.Theme.spacingSm
        opacity: (root.loading || root.error !== "") ? 0.12 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // ── Profile row ───────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.spacingSm

            Rectangle {
                width: 34; height: 34; radius: 17
                color: Services.Theme.accentGlow
                border.color: Services.Theme.accent; border.width: 1
                clip: true
                Image {
                    anchors.fill: parent
                    source:   root.userInfo.iconUrl || ""
                    fillMode: Image.PreserveAspectCrop
                    visible:  root.userInfo.iconUrl !== undefined && root.userInfo.iconUrl !== ""
                }
                Text {
                    anchors.centerIn: parent
                    text: root.userInfo.name ? root.userInfo.name.substring(0,1).toUpperCase() : "?"
                    font.family: Services.Theme.fontFamily; font.pixelSize: 13; font.weight: 600
                    color: Services.Theme.accent; visible: !root.userInfo.iconUrl
                }
            }

            ColumnLayout {
                spacing: 2
                Text {
                    text: root.userInfo.name ? "u/" + root.userInfo.name : "—"
                    font.family: Services.Theme.fontFamily; font.pixelSize: 12; font.weight: 600
                    color: Services.Theme.text
                }
                RowLayout {
                    spacing: 5
                    Text {
                        text: root.userInfo.karma !== undefined ? root.formatNum(root.userInfo.karma) + " karma" : ""
                        font.family: Services.Theme.fontFamily; font.pixelSize: 9
                        color: Services.Theme.textMuted; visible: root.userInfo.karma !== undefined
                    }
                    Text { text: "•"; font.pixelSize: 9; color: Services.Theme.textMuted; visible: root.userInfo.created !== undefined }
                    Text {
                        text: root.accountAge(root.userInfo.created)
                        font.family: Services.Theme.fontFamily; font.pixelSize: 9
                        color: Services.Theme.textMuted; visible: root.userInfo.created !== undefined
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: !root.loading; height: 20; radius: 5
                width: actLbl.implicitWidth + 10
                color: Services.Theme.accentGlow
                border.color: Services.Theme.accent; border.width: 1
                Text {
                    id: actLbl; anchors.centerIn: parent
                    text: root.formatNum(root.totalActivity) + " actions"
                    font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 600
                    color: Services.Theme.accent
                }
            }

            Rectangle {
                width: 20; height: 20; radius: 5
                color: refHov.containsMouse ? Services.Theme.accentGlow : "transparent"
                border.color: refHov.containsMouse ? Services.Theme.accent : Qt.rgba(1,1,1,0.08); border.width: 1
                PhosphorIcon { anchors.centerIn: parent; icon: "\uE094"; size: 10; clr: Services.Theme.textMuted }
                MouseArea {
                    id: refHov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.fetchAll()
                }
            }
        }

        // ── Top posts ─────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 3
            visible: root.topPosts.length > 0

            Repeater {
                model: root.topPosts
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.maximumHeight: 34
                    radius: 6
                    color: pH.containsMouse ? Qt.rgba(1,1,1,0.06) : Qt.rgba(1,1,1,0.03)
                    border.color: Qt.rgba(1,1,1,0.07); border.width: 1
                    Behavior on color { ColorAnimation { duration: 100 } }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 6
                        Text {
                            text: root.formatNum(modelData.score)
                            font.family: Services.Theme.fontFamily; font.pixelSize: 9; font.weight: 600
                            color: Services.Theme.accent; Layout.minimumWidth: 26
                        }
                        Text {
                            text: "r/" + modelData.subreddit
                            font.family: Services.Theme.fontFamily; font.pixelSize: 9
                            color: Services.Theme.textMuted; Layout.minimumWidth: 60; elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true; text: modelData.title || modelData.body || ""
                            font.family: Services.Theme.fontFamily; font.pixelSize: 10
                            color: Services.Theme.text; elide: Text.ElideRight
                        }
                    }
                    MouseArea { id: pH; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                }
            }
        }

        // ── Bar chart: top subreddits ──────────────────────────────────────
        Item {
            Layout.fillWidth: true
            // Height fits the number of bars dynamically
            height: root.topSubs.length * (barRowH + barGap) - barGap
            visible: root.topSubs.length > 0

            readonly property int barRowH: Math.max(14, Math.min(20, (root.height * 0.16) / 5))
            readonly property int barGap:  3

            Repeater {
                model: root.topSubs
                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property int rowH: parent.barRowH
                    readonly property int gap:  parent.barGap

                    x: 0; y: index * (rowH + gap)
                    width: parent.width; height: rowH

                    // Label on the left
                    Text {
                        id: subLabel
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        text: "r/" + modelData.name
                        font.family: Services.Theme.fontFamily; font.pixelSize: 8
                        color: Services.Theme.textMuted
                        width: 90; elide: Text.ElideRight
                    }

                    // Bar track
                    Rectangle {
                        id: track
                        anchors {
                            left: subLabel.right; leftMargin: 6
                            right: countLabel.left; rightMargin: 6
                            verticalCenter: parent.verticalCenter
                        }
                        height: rowH * 0.55; radius: 3
                        color: Qt.rgba(1,1,1,0.06)

                        // Filled bar — grows from RIGHT
                        Rectangle {
                            width: track.width * (modelData.count / root.topSubMax)
                            height: parent.height; radius: 3
                            anchors.right: parent.right
                            color: {
                                var t = index / Math.max(root.topSubs.length - 1, 1)
                                return Qt.rgba(
                                    0.49 - t * 0.12,
                                    0.82 - t * 0.28,
                                    0.49 - t * 0.12,
                                    0.75 + t * 0.10
                                )
                            }
                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }

                    // Count on the right
                    Text {
                        id: countLabel
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: modelData.count
                        font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 600
                        color: Services.Theme.accent
                        width: 24; horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }

        // ── Heatmap ───────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true
            height: root.moLabelH + 2 + root.heatH
            visible: !root.loading && root.error === ""

            Item {
                id: moRow
                anchors { left: parent.left; leftMargin: root.dowWidth; right: parent.right; top: parent.top }
                height: root.moLabelH; clip: true
                Row {
                    x: 0; height: root.moLabelH
                    Repeater {
                        model: root.monthLabels
                        Item {
                            required property var modelData
                            x: modelData.week * root.stride; width: 1; height: root.moLabelH
                            Text {
                                text: Qt.locale().monthName(modelData.month - 1, Locale.ShortFormat)
                                font.family: Services.Theme.fontFamily; font.pixelSize: 8
                                color: Services.Theme.textMuted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }

            Column {
                id: dowCol
                anchors { left: parent.left; top: moRow.bottom; topMargin: 2 }
                width: root.dowWidth; spacing: root.cellGap
                Repeater {
                    model: ["S","M","T","W","T","F","S"]
                    Text {
                        required property string modelData
                        required property int    index
                        width: root.dowWidth - 4; height: root.cellSize
                        text: index % 2 === 1 ? modelData : ""
                        font.family: Services.Theme.fontFamily; font.pixelSize: 7
                        color: Services.Theme.textMuted; verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Item {
                id: heatFlick
                anchors { left: dowCol.right; top: moRow.bottom; topMargin: 2; right: parent.right }
                height: root.heatH

                Repeater {
                    model: root.grid
                    Rectangle {
                        required property var modelData
                        required property int index
                        x: Math.floor(index / 7) * root.stride
                        y: (index % 7) * root.stride
                        width: root.cellSize; height: root.cellSize
                        radius: Math.max(2, root.cellSize * 0.2)
                        color: root.cellColor(modelData.count, modelData.isFuture)
                        border.color: modelData.isToday ? Services.Theme.accent : "transparent"; border.width: 1
                        Behavior on color { ColorAnimation { duration: 80 } }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered && !modelData.isFuture) {
                                    root.hoveredKey = modelData.key
                                    root.hoveredCount = modelData.count
                                    root.hoveredAny = true
                                } else if (!hovered && root.hoveredKey === modelData.key) {
                                    root.hoveredAny = false
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Footer ────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Text {
                text: root.hoveredAny
                    ? root.hoveredKey + "  ·  " + root.hoveredCount + (root.hoveredCount === 1 ? " action" : " actions")
                    : ""
                font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Services.Theme.accent
                opacity: root.hoveredAny ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            Item { Layout.fillWidth: true }
            Text { text: "Less"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Services.Theme.textMuted }
            Repeater {
                model: [0, 1, 2, 3, 5]
                Rectangle {
                    required property int modelData
                    width: root.cellSize; height: root.cellSize
                    radius: Math.max(2, root.cellSize * 0.2)
                    color: root.cellColor(modelData, false)
                }
            }
            Text { text: "More"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Services.Theme.textMuted }
        }
    }
}
