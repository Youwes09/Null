import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    property string username: "Youwes09"
    property var    weeks:    []

    Process {
        id: fetchProc
        command: [
            "sh", "-c",
            "gh api graphql -f query='{ user(login: \"" + root.username + "\") { contributionsCollection { contributionCalendar { weeks { contributionDays { contributionCount date } } } } } }'"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                try {
                    var data = JSON.parse(line)
                    root.weeks = data.data.user.contributionsCollection
                                     .contributionCalendar.weeks
                } catch(e) {}
            }
        }
    }

    Timer {
        interval: 3600000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: fetchProc.running = true
    }

    // Tooltip state
    property string hoveredDate:  ""
    property int    hoveredCount: 0
    property bool   hoveredVisible: false

    ColumnLayout {
        anchors.fill:    parent
        anchors.margins: Services.Theme.spacingMd
        spacing:         6

        Text {
            text:               "CONTRIBUTIONS  ·  " + root.username
            font.family:        Services.Theme.fontFamily
            font.pixelSize:     8; font.weight: 700; font.letterSpacing: 1.4
            color:              Services.Theme.textMuted
        }

        Item {
            Layout.fillWidth:  true
            Layout.fillHeight: true

            Row {
                id:           heatRow
                anchors.fill: parent
                spacing:      2

                Repeater {
                    model: root.weeks
                    Column {
                        required property var modelData
                        spacing: 2
                        Repeater {
                            model: modelData.contributionDays
                            Rectangle {
                                id:   cell
                                required property var modelData
                                readonly property int  count: modelData.contributionCount
                                readonly property string cellDate: modelData.date

                                width:  Math.max(4, (heatRow.width - root.weeks.length * 2)
                                        / Math.max(root.weeks.length, 1))
                                height: width; radius: 2

                                color: count === 0 ? Qt.rgba(1,1,1,0.06)
                                     : count < 3   ? Qt.rgba(0.49,0.62,0.49,0.30)
                                     : count < 6   ? Qt.rgba(0.49,0.62,0.49,0.52)
                                     : count < 10  ? Qt.rgba(0.49,0.62,0.49,0.75)
                                     :               "#7d9e7d"

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: {
                                        root.hoveredDate    = cell.cellDate
                                        root.hoveredCount   = cell.count
                                        root.hoveredVisible = true
                                    }
                                    onExited: { root.hoveredVisible = false }
                                }
                            }
                        }
                    }
                }
            }

            // Inline tooltip — no ToolTip attached object needed
            Rectangle {
                visible:  root.hoveredVisible
                x:        heatRow.mouseX !== undefined ? heatRow.mouseX : 0
                y:        -24
                width:    tipText.implicitWidth + 12
                height:   20; radius: 5
                color:    Qt.rgba(0.06, 0.08, 0.07, 0.95)
                border.color: Qt.rgba(1,1,1,0.12); border.width: 1
                z: 10

                Text {
                    id:              tipText
                    anchors.centerIn: parent
                    text:            root.hoveredDate + "  ·  " + root.hoveredCount
                    font.family:     Services.Theme.fontFamily; font.pixelSize: 9
                    color:           "#e8ede8"
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5
            Item { Layout.fillWidth: true }
            Text { text: "Less"; font.family: Services.Theme.fontFamily; font.pixelSize: 7; color: Services.Theme.textMuted }
            Repeater {
                model: [Qt.rgba(1,1,1,0.06), Qt.rgba(0.49,0.62,0.49,0.30),
                        Qt.rgba(0.49,0.62,0.49,0.52), Qt.rgba(0.49,0.62,0.49,0.75), "#7d9e7d"]
                Rectangle { required property var modelData; width: 8; height: 8; radius: 2; color: modelData }
            }
            Text { text: "More"; font.family: Services.Theme.fontFamily; font.pixelSize: 7; color: Services.Theme.textMuted }
        }
    }
}
