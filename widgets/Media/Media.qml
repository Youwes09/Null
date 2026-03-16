import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris

Item {
    id: root
    anchors.fill: parent

    readonly property MprisPlayer player: Mpris.players.values.length > 0
                                          ? Mpris.players.values[0]
                                          : null
    readonly property bool hasPlayer:  player !== null
    readonly property bool isPlaying:  hasPlayer && player.playbackState === MprisPlaybackState.Playing
    readonly property real trackLen:   hasPlayer && player.length > 0 ? player.length : 0

    property bool scrubbing:   false
    property real scrubTarget: 0.0

    property real  _basePosition:  0.0
    property real  _baseTimestamp: 0.0

    property real displayProgress: {
        if (scrubbing)  return scrubTarget
        if (!hasPlayer || trackLen <= 0) return 0
        return Math.min(_basePosition / trackLen, 1.0)
    }

    function _syncBase() {
        if (!player) return
        _basePosition  = player.position
        _baseTimestamp = Date.now() / 1000
    }

    onIsPlayingChanged: _syncBase()
    onHasPlayerChanged: _syncBase()

    Connections {
        target: root.player
        function onPositionChanged() { root._syncBase() }
        function onLengthChanged()   { root._syncBase() }
    }

    Timer {
        interval: 500
        running:  root.isPlaying && !root.scrubbing && root.trackLen > 0
        repeat:   true
        onTriggered: {
            var elapsed = Date.now() / 1000 - root._baseTimestamp
            root._basePosition = Math.min(
                root._basePosition + elapsed,
                root.trackLen
            )
            root._baseTimestamp = Date.now() / 1000
        }
    }

    function formatTime(secs) {
        var s = Math.floor(secs)
        var m = Math.floor(s / 60)
        return m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60)
    }

    function volumeIcon(v) {
        if (!root.hasPlayer || !root.player.volumeSupported) return "\uE44A"
        if (v <= 0.0) return "\uE45A"
        if (v <  0.5) return "\uE44C"
        return "\uE44A"
    }

    Item {
        anchors.fill: parent

        ClippingRectangle {
            anchors.fill: parent
            radius:       16
            color:        Qt.rgba(0, 0, 0, 0)

            Image {
                anchors.fill: parent
                source:       root.hasPlayer ? (root.player.trackArtUrl || "") : ""
                fillMode:     Image.PreserveAspectCrop
                opacity:      0.15
                visible:      source !== ""
                smooth:       true
                asynchronous: true
            }
        }

        RowLayout {
            anchors { fill: parent; margins: 20 }
            spacing: 20

            ClippingRectangle {
                id:                    artRect
                Layout.fillHeight:     true
                Layout.preferredWidth: height
                radius:       8
                color:        Qt.rgba(0.06, 0.08, 0.07, 0.75)
                border.color: artHover.containsMouse
                              ? Qt.rgba(1, 1, 1, 0.22)
                              : Qt.rgba(1, 1, 1, 0.10)
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 160 } }

                Image {
                    anchors.fill: parent
                    source:       root.hasPlayer ? (root.player.trackArtUrl || "") : ""
                    fillMode:     Image.PreserveAspectCrop
                    smooth:       true
                    asynchronous: true
                    visible:      source !== ""
                    opacity:      artHover.containsMouse ? 0.75 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }

                Text {
                    anchors.centerIn: parent
                    text:             "\uE33C"
                    font.family:      "Phosphor-Light"
                    font.pixelSize:   32
                    color:            Qt.rgba(1, 1, 1, 0.20)
                    visible:          !root.hasPlayer || (root.player.trackArtUrl || "") === ""
                }

                Text {
                    anchors.centerIn: parent
                    text:             "\uE3C6"
                    font.family:      "Phosphor-Light"
                    font.pixelSize:   28
                    color:            Qt.rgba(1, 1, 1, 0.85)
                    visible:          artHover.containsMouse && root.hasPlayer
                              && (root.player.trackArtUrl || "") !== ""
                }

                MouseArea {
                    id:           artHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    enabled:      root.hasPlayer
                    onClicked: {
                        if (!root.player) return
                        if (root.player.canRaise)
                            root.player.raise()
                        else
                            mmsgFocus.running = true
                    }
                }

                Process {
                    id:      mmsgFocus
                    running: false
                    command: [
                        "sh", "-c",
                        "TAG=$(mmsg -g -c 2>/dev/null | python3 -c \"\nimport sys,json\nclients=json.load(sys.stdin)\nappid='" + (root.hasPlayer ? (root.player.desktopEntry || "") : "") + "'\nfor c in clients:\n  if appid and appid.lower() in c.get('appid','').lower():\n    tags=c.get('tags',0)\n    import math\n    tag=int(math.log2(tags))+1 if tags>0 else 0\n    if tag>0: print(tag)\n    break\n\" 2>/dev/null); [ -n \"$TAG\" ] && mmsg -t $TAG"
                    ]
                }
            }

            ColumnLayout {
                Layout.fillWidth:  true
                Layout.fillHeight: true
                spacing:           0

                Item { Layout.fillHeight: true }

                Text {
                    text:                root.hasPlayer ? (root.player.identity || "") : "App Name"
                    font.family:         "Inter"
                    font.pixelSize:      12
                    font.letterSpacing:  1.5
                    font.weight:         Font.Medium
                    color:               root.hasPlayer ? "#7d9e7d" : Qt.rgba(1, 1, 1, 0.10)
                    Layout.bottomMargin: 5
                }

                Text {
                    text:             root.hasPlayer ? (root.player.trackTitle || "Unknown Title") : "No track"
                    font.family:      "Inter"
                    font.pixelSize:   22
                    font.weight:      Font.Medium
                    color:            root.hasPlayer ? "#e8ede8" : Qt.rgba(1, 1, 1, 0.12)
                    elide:            Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: {
                        if (!root.hasPlayer) return "Artist  ·  Album"
                        var a = root.player.trackArtist || "Unknown Artist"
                        var b = root.player.trackAlbum  || ""
                        return b !== "" ? a + "  ·  " + b : a
                    }
                    font.family:      "Inter"
                    font.pixelSize:   12
                    color:            root.hasPlayer ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.10)
                    elide:            Text.ElideRight
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                }

                Item { Layout.fillHeight: true }

                Item {
                    Layout.fillWidth:    true
                    height:              16
                    Layout.bottomMargin: 6

                    Text {
                        anchors { left: parent.left; bottom: parent.top; bottomMargin: 3 }
                        text:           root.hasPlayer && root.player.positionSupported
                                        ? root.formatTime(root.scrubbing
                                            ? root.scrubTarget * root.trackLen
                                            : root._basePosition)
                                        : ""
                        font.family:    "Inter"
                        font.pixelSize: 10
                        color:          Qt.rgba(1, 1, 1, 0.35)
                    }
                    Text {
                        anchors { right: parent.right; bottom: parent.top; bottomMargin: 3 }
                        text:           root.hasPlayer && root.player.lengthSupported
                                        ? root.formatTime(root.trackLen)
                                        : ""
                        font.family:    "Inter"
                        font.pixelSize: 10
                        color:          Qt.rgba(1, 1, 1, 0.35)
                    }

                    Rectangle {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        height: 3; radius: 2
                        color:  Qt.rgba(1, 1, 1, 0.10)
                    }
                    Rectangle {
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        width:  parent.width * root.displayProgress
                        height: 3; radius: 2
                        color:  "#7d9e7d"
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x:      parent.width * root.displayProgress - width / 2
                        width:  scrubArea.containsMouse || root.scrubbing ? 12 : 0
                        height: width; radius: width / 2
                        color:  "#e8ede8"
                        Behavior on width { NumberAnimation { duration: 140 } }
                    }

                    MouseArea {
                        id:           scrubArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled:      root.hasPlayer && root.player.canSeek
                        onPressed:         function(e) { root.scrubbing = true;  root.scrubTarget = Math.max(0, Math.min(1, e.x / width)) }
                        onPositionChanged: function(e) { if (root.scrubbing) root.scrubTarget = Math.max(0, Math.min(1, e.x / width)) }
                        onReleased:        function(e) {
                            if (root.player && root.player.canSeek)
                                root.player.position = root.scrubTarget * root.trackLen
                            root.scrubbing = false
                            root._syncBase()
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing:          4

                    MediaButton {
                        icon:      "\uE5A4"
                        enabled:   root.hasPlayer && root.player.canGoPrevious
                        onClicked: { if (root.player) root.player.previous() }
                    }
                    MediaButton {
                        icon:      root.isPlaying ? "\uE39E" : "\uE3D0"
                        iconSize:  20
                        accent:    true
                        enabled:   root.hasPlayer && root.player.canTogglePlaying
                        onClicked: { if (root.player) root.player.togglePlaying() }
                    }
                    MediaButton {
                        icon:      "\uE5A6"
                        enabled:   root.hasPlayer && root.player.canGoNext
                        onClicked: { if (root.player) root.player.next() }
                    }

                    Item { Layout.fillWidth: true }

                    MediaButton {
                        icon:    "\uE422"
                        enabled: root.hasPlayer && root.player.shuffleSupported
                        dim:     root.hasPlayer && root.player.shuffleSupported && !root.player.shuffle
                        onClicked: {
                            if (root.player && root.player.canControl && root.player.shuffleSupported)
                                root.player.shuffle = !root.player.shuffle
                        }
                    }
                    MediaButton {
                        icon:    root.hasPlayer && root.player.loopState === MprisLoopState.Track
                                 ? "\uE3F8" : "\uE3F6"
                        enabled: root.hasPlayer && root.player.loopSupported
                        dim:     root.hasPlayer && root.player.loopSupported
                                 && root.player.loopState === MprisLoopState.None
                        onClicked: {
                            if (!root.player || !root.player.canControl || !root.player.loopSupported) return
                            if (root.player.loopState === MprisLoopState.None)
                                root.player.loopState = MprisLoopState.Playlist
                            else if (root.player.loopState === MprisLoopState.Playlist)
                                root.player.loopState = MprisLoopState.Track
                            else
                                root.player.loopState = MprisLoopState.None
                        }
                    }

                    Item {
                        width:   volRow.implicitWidth
                        height:  36
                        visible: root.hasPlayer && root.player.volumeSupported

                        RowLayout {
                            id:               volRow
                            anchors.centerIn: parent
                            spacing:          6

                            Text {
                                text:           root.volumeIcon(root.hasPlayer ? root.player.volume : 1.0)
                                font.family:    "Phosphor-Light"
                                font.pixelSize: 16
                                color:          Qt.rgba(1, 1, 1, 0.45)
                            }

                            Item {
                                width:  72
                                height: 36

                                Rectangle {
                                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                    height: 3; radius: 2
                                    color:  Qt.rgba(1, 1, 1, 0.10)
                                }
                                Rectangle {
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                    width:  parent.width * (root.hasPlayer ? root.player.volume : 0)
                                    height: 3; radius: 2
                                    color:  Qt.rgba(1, 1, 1, 0.45)
                                    Behavior on width { NumberAnimation { duration: 80 } }
                                }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x:      parent.width * (root.hasPlayer ? root.player.volume : 0) - width / 2
                                    width:  volArea.containsMouse || volArea.pressed ? 10 : 0
                                    height: width; radius: width / 2
                                    color:  "#e8ede8"
                                    Behavior on width { NumberAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id:           volArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled:      root.hasPlayer && root.player.canControl && root.player.volumeSupported
                                    onPressed:         function(e) { if (root.player) root.player.volume = Math.max(0, Math.min(1, e.x / width)) }
                                    onPositionChanged: function(e) { if (pressed && root.player) root.player.volume = Math.max(0, Math.min(1, e.x / width)) }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }

    component MediaButton: Item {
        property string icon:     ""
        property int    iconSize: 17
        property bool   accent:   false
        property bool   dim:      false
        property bool   enabled:  true
        signal clicked()

        width:  38
        height: 38
        property bool hovered: false

        Rectangle {
            anchors.centerIn: parent
            width:  32; height: 32; radius: 7
            color:  parent.accent
                    ? Qt.rgba(0.49, 0.62, 0.49, parent.hovered ? 0.26 : 0.16)
                    : Qt.rgba(1, 1, 1, parent.hovered ? 0.09 : 0.04)
            border.color: parent.accent
                          ? Qt.rgba(0.49, 0.62, 0.49, 0.28)
                          : Qt.rgba(1, 1, 1, parent.hovered ? 0.12 : 0.07)
            border.width: 1
            Behavior on color        { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }
        }

        Text {
            anchors.centerIn: parent
            text:             parent.icon
            font.family:      "Phosphor-Light"
            font.pixelSize:   parent.iconSize
            color: {
                if (!parent.enabled) return Qt.rgba(1, 1, 1, 0.18)
                if (parent.accent)   return "#7d9e7d"
                if (parent.dim)      return Qt.rgba(1, 1, 1, 0.28)
                return Qt.rgba(1, 1, 1, 0.70)
            }
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            enabled:      parent.enabled
            cursorShape:  Qt.PointingHandCursor
            onEntered:    parent.hovered = true
            onExited:     parent.hovered = false
            onClicked:    parent.clicked()
        }
    }
}
