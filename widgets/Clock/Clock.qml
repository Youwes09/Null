import QtQuick
import QtQuick.Layouts

Item {
    id: root
    anchors.fill: parent

    readonly property var months: ["JAN","FEB","MAR","APR","MAY","JUN",
                                   "JUL","AUG","SEP","OCT","NOV","DEC"]
    readonly property var days:   ["SUN","MON","TUE","WED","THU","FRI","SAT"]

    function pad(n) { return n < 10 ? "0" + n : "" + n }
    function fmt12(d) {
        var h = d.getHours() % 12
        if (h === 0) h = 12
        return h + ":" + pad(d.getMinutes())
    }

    property string timeStr:  ""
    property string dayName:  ""
    property string dayNum:   ""
    property string monthStr: ""
    property int    seconds:  0

    function tick() {
        var d    = new Date()
        timeStr  = fmt12(d)
        dayName  = days[d.getDay()]
        dayNum   = pad(d.getDate())
        monthStr = months[d.getMonth()]
        seconds  = d.getSeconds()
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.tick()
    }

    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 0

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text:               root.dayName
                font.family:        "Inter"
                font.pixelSize:     13
                font.weight:        Font.Medium
                color:              "#7d9e7d"
                font.letterSpacing: 2.5
                Layout.alignment:   Qt.AlignBottom
                Layout.bottomMargin: 6
            }

            Text {
                text:               root.dayNum + "  " + root.monthStr
                font.family:        "Inter"
                font.pixelSize:     13
                color:              Qt.rgba(1, 1, 1, 0.28)
                font.letterSpacing: 1.5
                Layout.alignment:   Qt.AlignBottom
                Layout.bottomMargin: 6
            }
        }

        Text {
            text:               root.timeStr
            font.family:        "Inter"
            font.pixelSize:     72
            font.weight:        Font.Light
            color:              "#e8ede8"
            font.letterSpacing: -2
            Layout.fillWidth:   true
            Layout.topMargin:   -4
        }

        RowLayout {
            Layout.fillWidth:  true
            Layout.topMargin:  8
            spacing:           10

            Item {
                Layout.fillWidth: true
                height:           2

                Rectangle {
                    anchors.fill: parent
                    radius:       1
                    color:        Qt.rgba(1, 1, 1, 0.07)
                }
                Rectangle {
                    width:  parent.width * (root.seconds / 59)
                    height: parent.height
                    radius: 1
                    color:  "#7d9e7d"
                }
            }

            Text {
                text:               root.pad(root.seconds) + "s"
                font.family:        "Inter"
                font.pixelSize:     11
                color:              Qt.rgba(1, 1, 1, 0.20)
                font.letterSpacing: 0.5
                Layout.alignment:   Qt.AlignVCenter
            }
        }

        Item { Layout.fillHeight: true }
    }
}
