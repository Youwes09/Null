import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    property int instanceIndex: 0

    readonly property var   proj:       { var p = Services.ProjectStore.projects; return (instanceIndex >= 0 && instanceIndex < p.length) ? p[instanceIndex] : null }
    readonly property bool  valid:      proj !== null
    readonly property bool  hasGithub:  valid && proj.hasGithub === true
    readonly property color accentColor: valid ? Qt.color(proj.accent) : Qt.color("#7d9e7d")

    // ── State ─────────────────────────────────────────────────────────────────
    property string branch:     ""
    property int    dirtyCount: 0
    property var    logs:       []   // [{hash, msg, age}]
    property int    openPRs:    0
    property int    openIssues: 0

    // ── Refresh ───────────────────────────────────────────────────────────────
    Timer {
        interval: 60000; running: root.valid; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!root.valid) return
            branchProc.running = true
            logProc.running    = true
            dirtyProc.running  = true
            if (root.hasGithub) { prProc.running = true; issueProc.running = true }
        }
    }

    Process {
        id: branchProc
        command: root.valid ? ["git", "-C", root.proj.dir, "branch", "--show-current"] : []
        stdout: SplitParser { onRead: function(l) { root.branch = l.trim() } }
    }
    Process {
        id: logProc
        command: root.valid ? ["sh", "-c", "git -C " + root.proj.dir + " log -4 --format=%h|%s|%ar"] : []
        stdout: SplitParser {
            onRead: function(l) {
                var p = l.trim().split("|")
                if (p.length >= 3) root.logs.push({ hash: p[0], msg: p[1], age: p[2] }), root.logsChanged()
            }
        }
        onRunningChanged: if (running) root.logs = []
    }
    Process {
        id: dirtyProc
        command: root.valid ? ["sh", "-c", "git -C " + root.proj.dir + " status --porcelain | wc -l"] : []
        stdout: SplitParser { onRead: function(l) { root.dirtyCount = parseInt(l.trim()) || 0 } }
    }
    Process {
        id: prProc
        command: root.hasGithub ? ["sh", "-c", "gh pr list --repo " + root.proj.remote + " --state open --json number | python3 -c 'import sys,json;print(len(json.load(sys.stdin)))'"] : []
        stdout: SplitParser { onRead: function(l) { root.openPRs = parseInt(l.trim()) || 0 } }
    }
    Process {
        id: issueProc
        command: root.hasGithub ? ["sh", "-c", "gh issue list --repo " + root.proj.remote + " --state open --json number | python3 -c 'import sys,json;print(len(json.load(sys.stdin)))'"] : []
        stdout: SplitParser { onRead: function(l) { root.openIssues = parseInt(l.trim()) || 0 } }
    }

    // ── Launch ────────────────────────────────────────────────────────────────
    Process { id: launchProc }
    function launch() {
        if (!root.valid || !root.proj.tagLayout || root.proj.tagLayout.length === 0) return

        // mmsg -t <n>        — switch to tag n
        // mango -d spawn <cmd> — spawn app on currently viewed tag
        // Restore original tag at the end so the dashboard stays visible
        var cmds = []
        cmds.push("ORIG=$(mmsg -g -t)")

        for (var i = 0; i < root.proj.tagLayout.length; i++) {
            var slot = root.proj.tagLayout[i]
            cmds.push("mmsg -t " + slot.tag)
            cmds.push("sleep 0.15")
            for (var j = 0; j < slot.cmds.length; j++) {
                var cmd = slot.cmds[j].replace("{dir}", root.proj.dir)
                cmds.push("mango -d spawn " + cmd)
                cmds.push("sleep 0.15")
            }
        }

        // Return to original tag so the dashboard scratchpad is still visible
        cmds.push("mmsg -t $ORIG")
        launchProc.command = ["sh", "-c", cmds.join(" && ")]
        launchProc.running = true
    }

    // ── UI ────────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors { fill: parent; margins: Services.Theme.spacingMd }
        spacing: 0

        // Header
        RowLayout {
            Layout.fillWidth: true; Layout.bottomMargin: 8; spacing: 8
            Rectangle { width: 3; height: 14; radius: 2; color: root.accentColor }
            Text {
                text: root.valid ? root.proj.name.toUpperCase() : "—"
                font.family: Services.Theme.fontFamily; font.pixelSize: 9
                font.weight: 700; font.letterSpacing: 1.4
                color: root.accentColor; Layout.fillWidth: true; elide: Text.ElideRight
            }
            Rectangle {
                visible: root.valid && root.proj.tagLayout && root.proj.tagLayout.length > 0
                width: 24; height: 20; radius: 5
                color:        launchHov.containsMouse ? Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.22) : Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.10)
                border.color: Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.35); border.width: 1
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { anchors.centerIn: parent; text: "\uE3D0"; font.family: "Phosphor-Light"; font.pixelSize: 11; color: root.accentColor }
                MouseArea { id: launchHov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.launch() }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06); Layout.bottomMargin: 8 }

        // Branch + dirty
        RowLayout {
            Layout.fillWidth: true; Layout.bottomMargin: 8; spacing: 6
            Text { text: "\uE3CC"; font.family: "Phosphor-Light"; font.pixelSize: 11; color: Services.Theme.textMuted }
            Text { text: root.branch || "—"; font.family: Services.Theme.fontFamily; font.pixelSize: 10; color: "#e8ede8"; Layout.fillWidth: true; elide: Text.ElideRight }
            Rectangle {
                visible: root.dirtyCount > 0
                width: dl.implicitWidth + 8; height: 16; radius: 4
                color: Qt.rgba(1,0.75,0.3,0.10); border.color: Qt.rgba(1,0.75,0.3,0.28); border.width: 1
                Text { id: dl; anchors.centerIn: parent; text: root.dirtyCount + " dirty"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Qt.rgba(1,0.75,0.3,0.85) }
            }
        }

        // Commits — fixed rows, no fill height
        Repeater {
            model: root.logs.slice(0, 4)
            delegate: Item {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                height: 26

                RowLayout {
                    anchors { fill: parent; topMargin: 2; bottomMargin: 2; rightMargin: 2 }
                    spacing: 6
                    Text {
                        text: modelData.hash; font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 600
                        color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.60)
                    }
                    Text {
                        text: modelData.msg; font.family: Services.Theme.fontFamily; font.pixelSize: 9
                        color: index === 0 ? "#e8ede8" : Qt.rgba(1,1,1,0.45)
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    Text {
                        text: modelData.age; font.family: Services.Theme.fontFamily; font.pixelSize: 8
                        color: Services.Theme.textMuted
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.rgba(1,1,1,0.04) }
            }
        }

        // No commits placeholder — only shown if empty
        Text {
            visible: root.logs.length === 0
            text: "No commits"; font.family: Services.Theme.fontFamily; font.pixelSize: 9
            color: Qt.rgba(1,1,1,0.15); Layout.topMargin: 4; Layout.bottomMargin: 4
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06); Layout.topMargin: 8; Layout.bottomMargin: 8 }

        // GitHub stats
        RowLayout {
            Layout.fillWidth: true; spacing: 6
            visible: root.hasGithub

            StatPill { label: "PRs";    value: root.openPRs;    accent: root.accentColor }
            StatPill { label: "Issues"; value: root.openIssues; accent: Qt.color("#e06c6c") }
            Item { Layout.fillWidth: true }
        }

        // Local-only badge
        Rectangle {
            visible: root.valid && !root.hasGithub
            width: lo.implicitWidth + 10; height: 16; radius: 4
            color: Qt.rgba(1,1,1,0.03); border.color: Qt.rgba(1,1,1,0.09); border.width: 1
            Layout.bottomMargin: 4
            Text { id: lo; anchors.centerIn: parent; text: "local only"; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Qt.rgba(1,1,1,0.25) }
        }

        // Tag strip
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 6; spacing: 3
            visible: root.valid && root.proj.tagLayout && root.proj.tagLayout.length > 0
            Repeater {
                model: root.valid ? root.proj.tagLayout : []
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; height: 16; radius: 4
                    color: Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.07)
                    border.color: Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.18); border.width: 1
                    Text { anchors.centerIn: parent; text: modelData.tag.toString(); font.family: Services.Theme.fontFamily; font.pixelSize: 8; font.weight: 600; color: Qt.rgba(root.accentColor.r,root.accentColor.g,root.accentColor.b,0.55) }
                }
            }
        }
    }

    component StatPill: Rectangle {
        property string label: ""; property int value: 0; property color accent: "#7d9e7d"
        width: spr.implicitWidth + 12; height: 18; radius: 4
        color: Qt.rgba(accent.r,accent.g,accent.b,0.08); border.color: Qt.rgba(accent.r,accent.g,accent.b,0.22); border.width: 1
        RowLayout { id: spr; anchors.centerIn: parent; spacing: 4
            Text { text: value.toString(); font.family: Services.Theme.fontFamily; font.pixelSize: 9; font.weight: 700; color: Qt.rgba(parent.parent.accent.r,parent.parent.accent.g,parent.parent.accent.b,0.9) }
            Text { text: label; font.family: Services.Theme.fontFamily; font.pixelSize: 8; color: Services.Theme.textMuted }
        }
    }
}
