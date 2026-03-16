import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    anchors.fill: parent

    property string city:        "Loading..."
    property string condition:   "—"
    property string tempC:       "—"
    property string highC:       "—"
    property string lowC:        "—"
    property int    weatherCode: -1
    property bool   loading:     true
    property var    hourly:      []

    function wmoDesc(code) {
        var m = {0:"Clear",1:"Mostly Clear",2:"Partly Cloudy",3:"Overcast",
                 45:"Fog",48:"Icy Fog",51:"Light Drizzle",53:"Drizzle",
                 55:"Heavy Drizzle",61:"Light Rain",63:"Rain",65:"Heavy Rain",
                 71:"Light Snow",73:"Snow",75:"Heavy Snow",80:"Showers",
                 81:"Heavy Showers",95:"Thunderstorm",99:"Heavy Thunderstorm"}
        return m[code] || "Unknown"
    }

    function wmoIcon(code) {
        if (code < 0)   return "\uEB44"
        if (code === 0) return "\uE472"
        if (code <= 2)  return "\uE540"
        if (code <= 3)  return "\uE1AA"
        if (code <= 49) return "\uE53C"
        if (code <= 59) return "\uE1B4"
        if (code <= 69) return "\uE1B4"
        if (code <= 79) return "\uE1B8"
        if (code <= 84) return "\uE1B4"
        if (code <= 90) return "\uE5AA"
        return "\uE1B2"
    }

    function _setHourly(next) {
        if (root.hourly.length === next.length) {
            var same = true
            for (var i = 0; i < next.length; i++) {
                if (root.hourly[i].time !== next[i].time ||
                    root.hourly[i].temp !== next[i].temp ||
                    root.hourly[i].code !== next[i].code) {
                    same = false; break
                }
            }
            if (same) return
        }
        root.hourly = next
    }

    Process {
        id: geoFetch
        command: ["curl", "-sf", "--max-time", "5",
                  "http://ip-api.com/json/?fields=lat,lon,city,country"]
        property string buf: ""
        property real   lat: 0
        property real   lon: 0
        running: true
        stdout: SplitParser { onRead: function(d) { geoFetch.buf += d } }
        onExited: function(code) {
            if (code !== 0) { root.city = "Offline"; root.loading = false; return }
            try {
                var g = JSON.parse(buf)
                lat = g.lat; lon = g.lon
                root.city = g.city + ", " + g.country
                meteoFetch.running = true
            } catch(e) { root.city = "Error"; root.loading = false }
        }
    }

    Process {
        id: meteoFetch
        property string buf: ""
        command: [
            "curl", "-sf", "--max-time", "8",
            "https://api.open-meteo.com/v1/forecast" +
            "?latitude="  + geoFetch.lat + "&longitude=" + geoFetch.lon +
            "&current=temperature_2m,weather_code" +
            "&hourly=temperature_2m,weather_code" +
            "&daily=temperature_2m_max,temperature_2m_min" +
            "&timezone=auto&forecast_days=2&temperature_unit=fahrenheit"
        ]
        stdout: SplitParser { onRead: function(d) { meteoFetch.buf += d } }
        onExited: function(code) {
            if (code !== 0 || buf.trim() === "") { root.city = "Unavailable"; root.loading = false; return }
            try {
                var j = JSON.parse(buf); var cur = j.current
                root.tempC       = Math.round(cur.temperature_2m) + "°F"
                root.weatherCode = cur.weather_code
                root.condition   = wmoDesc(cur.weather_code)
                root.highC       = Math.round(j.daily.temperature_2m_max[0]) + "°F"
                root.lowC        = Math.round(j.daily.temperature_2m_min[0]) + "°F"
                var now = new Date(); var hour = now.getHours(); var hrs = []
                for (var i = 0; i < 5; i++) {
                    var idx = hour + i
                    if (idx >= j.hourly.time.length) break
                    var h = idx % 24
                    var isNow = i === 0
                    var isPastMidnight = idx >= 24
                    var label = isNow ? "Now"
                              : isPastMidnight && h === 0 ? "12am"
                              : (h % 12 || 12) + (h < 12 ? "am" : "pm")
                    hrs.push({
                        time: label,
                        temp: Math.round(j.hourly.temperature_2m[idx]) + "°F",
                        code: j.hourly.weather_code[idx]
                    })
                }
                root._setHourly(hrs)
                root.loading = false
            } catch(e) { root.city = "Parse error"; root.loading = false }
        }
    }

    Timer {
        interval: 600000; running: true; repeat: true
        onTriggered: { geoFetch.buf = ""; meteoFetch.buf = ""; root.loading = true; geoFetch.running = true }
    }

    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 0

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing:          10

            Text {
                text:               root.city
                font.family:        "Inter"
                font.pixelSize:     13
                font.weight:        Font.Medium
                color:              Qt.rgba(1, 1, 1, 0.38)
                font.letterSpacing: 0.5
                elide:              Text.ElideRight
                Layout.fillWidth:   true
                Layout.alignment:   Qt.AlignBottom
                Layout.bottomMargin: 6
            }

            Text {
                text:               root.condition
                font.family:        "Inter"
                font.pixelSize:     13
                color:              Qt.rgba(1, 1, 1, 0.28)
                font.letterSpacing: 0.5
                Layout.alignment:   Qt.AlignBottom
                Layout.bottomMargin: 6
            }
        }

        RowLayout {
            Layout.fillWidth:  true
            Layout.topMargin:  -4
            spacing:           0

            Text {
                text:               root.tempC
                font.family:        "Inter"
                font.pixelSize:     72
                font.weight:        Font.Light
                color:              "#e8ede8"
                font.letterSpacing: -2
                Layout.fillWidth:   true
            }

            Text {
                text:             root.wmoIcon(root.weatherCode)
                font.family:      "Phosphor-Light"
                font.pixelSize:   38
                color:            "#7d9e7d"
                Layout.alignment: Qt.AlignVCenter
            }
        }

        RowLayout {
            Layout.fillWidth:  true
            Layout.topMargin:  8
            spacing:           8

            Text {
                text:           "H " + root.highC
                font.family:    "Inter"
                font.pixelSize: 11
                color:          Qt.rgba(1, 1, 1, 0.38)
            }
            Text {
                text:           "|"
                font.family:    "Inter"
                font.pixelSize: 10
                color:          Qt.rgba(1, 1, 1, 0.12)
            }
            Text {
                text:           "L " + root.lowC
                font.family:    "Inter"
                font.pixelSize: 11
                color:          Qt.rgba(1, 1, 1, 0.22)
            }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
            Layout.fillWidth:    true
            Layout.bottomMargin: 10
            height:              1
            color:               Qt.rgba(1, 1, 1, 0.07)
            visible:             root.hourly.length > 0
        }

        Row {
            Layout.fillWidth: true
            visible:          root.hourly.length > 0
            spacing:          0

            Repeater {
                model: root.hourly

                Item {
                    width:  parent.width / root.hourly.length
                    height: 64

                    Column {
                        anchors.centerIn: parent
                        spacing:          5

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:               modelData.time
                            font.family:        "Inter"
                            font.pixelSize:     11
                            font.letterSpacing: 0.3
                            color:              Qt.rgba(1, 1, 1, 0.30)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:           root.wmoIcon(modelData.code)
                            font.family:    "Phosphor-Light"
                            font.pixelSize: 20
                            color:          Qt.rgba(1, 1, 1, 0.50)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:           modelData.temp
                            font.family:    "Inter"
                            font.pixelSize: 12
                            font.weight:    Font.Medium
                            color:          "#e8ede8"
                        }
                    }
                }
            }
        }
    }
}
