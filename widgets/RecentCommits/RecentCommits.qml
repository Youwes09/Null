import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    property var commits: []   // [{ repo, hash, msg, age, hasGithub, accent }]

    // Build a combined git log command across all project dirs
    function buildCmd() {
        var parts = []
        var projects = Services.ProjectStore.projects
        for (var i = 0; i < projects.length; i++) {
            var p = projects[i]
            // Output: reponame|hash|subject|reltime
            parts.push(
                "git -C " + p.dir + " log -3 --format=\"" +
                p.name + "|%h|%s|%ar\" 2>/dev/null"
            )
        }
        return parts.join("; ")
    }

    Process {
        id: fetchProc
        command: ["sh", "-c", root.buildCmd()]
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split("|")
                if (parts.length < 4) return
                var repoName = parts[0]
                var proj = null
                var projects = Services.ProjectStore.projects
                for (var i = 0; i < projects.length; i++) {
                    if (projects[i].name === repoName) { proj = projects[i]; break }
                }
                root.commits.push({
                    repo:   repoName,
                    hash:   parts[1],
                    msg:    parts[2],
                    age:    parts[3],
                    accent: proj ? proj.accent : "#7d9e7d"
                })
                root.commitsChanged()
            }
        }
        onRunningChanged: if (!running) { /* sort by most recent not needed, already ordered */ }
    }

    Timer {
        interval: 120000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { root.commits = []; fetchProc.running = true }
    }

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         6

        Text {
            text:               "RECENT COMMITS"
            font.family:        Services.Theme.fontFamily
            font.pixelSize:     8
            font.weight:        700
            font.letterSpacing: 1.4
            color:              Services.Theme.textMuted
        }

        ListView {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            model:             root.commits
            clip:              true
            spacing:           1

            delegate: Item {
                required property var  modelData
                width:  ListView.view.width
                height: 32

                RowLayout {
                    anchors { fill: parent; leftMargin: 0; rightMargin: 4 }
                    spacing: 8

                    // Repo color pip
                    Rectangle {
                        width: 2; height: 20; radius: 1
                        color: modelData.accent
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // Commit info
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text:             modelData.msg
                            font.family:      Services.Theme.fontFamily
                            font.pixelSize:   10
                            color:            "#e8ede8"
                            elide:            Text.ElideRight
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            spacing: 6
                            Text {
                                text:        modelData.repo
                                font.family: Services.Theme.fontFamily
                                font.pixelSize: 8
                                color:       Qt.rgba(
                                                 Qt.color(modelData.accent).r,
                                                 Qt.color(modelData.accent).g,
                                                 Qt.color(modelData.accent).b, 0.75)
                            }
                            Text {
                                text:        modelData.hash
                                font.family: Services.Theme.fontFamily
                                font.pixelSize: 8; font.weight: 600
                                color:       Qt.rgba(1,1,1,0.30)
                            }
                            Text {
                                text:        modelData.age
                                font.family: Services.Theme.fontFamily
                                font.pixelSize: 8
                                color:       Services.Theme.textMuted
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width; height: 1
                    color: Qt.rgba(1,1,1,0.04)
                }
            }
        }
    }
}
