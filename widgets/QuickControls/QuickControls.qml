import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    // ── State ─────────────────────────────────────────────────────────────────
    property real masterVolume: 0.5
    property real pcmVolume:    0.0
    property real brightness:   0.8
    property real micVolume:    0.8
    property bool masterMuted:  false
    property bool micMuted:     false
    property string profile:    "Balanced"   // Quiet | Balanced | Performance

    Component.onCompleted: {
        getMaster.running     = true
        getMasterMute.running = true
        getPCM.running        = true
        getBrightness.running = true
        getMicVolume.running  = true
        getMicMute.running    = true
        getProfile.running   = true
    }

    // ── Readers ───────────────────────────────────────────────────────────────
    Process {
        id: getMaster
        command: ["sh", "-c", "amixer -c 2 sget Master | grep -oP '\\d+(?=%)' | head -1"]
        stdout: SplitParser {
            onRead: function(l) { var v=parseInt(l.trim()); if(!isNaN(v)) root.masterVolume=Math.min(v,100)/100 }
        }
    }
    Process {
        id: getMasterMute
        command: ["sh", "-c", "amixer -c 2 sget Master | grep -oE '\\[(on|off)\\]' | head -1"]
        stdout: SplitParser { onRead: function(l) { root.masterMuted = l.indexOf("off") !== -1 } }
    }
    Process {
        id: getPCM
        command: ["sh", "-c", "amixer -c 2 sget PCM | grep -oP '\\d+(?=%)' | head -1"]
        stdout: SplitParser {
            onRead: function(l) { var v=parseInt(l.trim()); if(!isNaN(v)) root.pcmVolume=Math.min(v,100)/100 }
        }
    }
    Process {
        id: getBrightness
        command: ["sh", "-c", "brightnessctl -m | awk -F, '{print $4}' | tr -d '%'"]
        stdout: SplitParser {
            onRead: function(l) { var v=parseInt(l.trim()); if(!isNaN(v)) root.brightness=v/100 }
        }
    }
    Process {
        id: getMicVolume
        command: ["sh", "-c", "pactl get-source-volume @DEFAULT_SOURCE@ | grep -oP '\\d+(?=%)' | head -1"]
        stdout: SplitParser {
            onRead: function(l) { var v=parseInt(l.trim()); if(!isNaN(v)) root.micVolume=Math.min(v/100,1.5) }
        }
    }
    Process {
        id: getMicMute
        command: ["sh", "-c", "pactl get-source-mute @DEFAULT_SOURCE@"]
        stdout: SplitParser { onRead: function(l) { root.micMuted = l.indexOf("yes") !== -1 } }
    }

    // ── Setters ───────────────────────────────────────────────────────────────
    function setMaster(v) {
        root.masterVolume = v
        setMasterProc.command = ["sh","-c","amixer -c 2 sset Master " + Math.round(v*100) + "%"]
        setMasterProc.running = true
    }
    function toggleMasterMute() {
        root.masterMuted = !root.masterMuted
        masterMuteProc.command = ["sh","-c","amixer -c 2 sset Master " + (root.masterMuted ? "mute" : "unmute")]
        masterMuteProc.running = true
    }
    function setPCM(v) {
        root.pcmVolume = v
        setPCMProc.command = ["sh","-c","amixer -c 2 sset PCM " + Math.round(v*100) + "%"]
        setPCMProc.running = true
    }
    function setBrightness(v) {
        root.brightness = v
        setBrtProc.command = ["brightnessctl", "set", Math.round(v*100)+"%"]
        setBrtProc.running = true
    }
    function setMicVolume(v) {
        root.micVolume = v
        setMicProc.command = ["pactl", "set-source-volume", "@DEFAULT_SOURCE@", Math.round(v*100)+"%"]
        setMicProc.running = true
    }
    function toggleMicMute() {
        root.micMuted = !root.micMuted
        micMuteProc.running = true
    }

    function setProfile(p) {
        root.profile = p
        setProfileProc.command = ["asusctl", "profile", "set", p]
        setProfileProc.running = true
    }

    Process { id: setMasterProc }
    Process { id: masterMuteProc }
    Process { id: setPCMProc }
    Process { id: setBrtProc }
    Process { id: setMicProc }

    Process {
        id: getProfile
        command: ["sh", "-c", "asusctl profile get | head -1 | awk '{print $NF}'"]
        stdout: SplitParser {
            onRead: function(l) {
                var p = l.trim()
                if (p === "Quiet" || p === "Balanced" || p === "Performance") root.profile = p
            }
        }
    }
    Process {
        id: setProfileProc
        onRunningChanged: if (!running) getProfile.running = true
    }
    Process { id: micMuteProc; command: ["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"] }

    // ── UI ────────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Services.Theme.spacingMd
        spacing: 0

        Text {
            text: "QUICK CONTROLS"
            font.family: Services.Theme.fontFamily
            font.pixelSize: 8; font.weight: 700; font.letterSpacing: 1.4
            color: Services.Theme.textMuted
            Layout.bottomMargin: 10
        }

        // ── Master Volume ─────────────────────────────────────────────────────
        ControlRow {
            Layout.fillWidth: true
            iconName:    root.masterMuted ? "\uE458" : root.masterVolume > 0.6 ? "\uE44A" : root.masterVolume > 0.1 ? "\uE44C" : "\uE458"
            label:       "Master"
            sliderValue: root.masterMuted ? 0 : root.masterVolume
            maxValue:    1.0
            isMuted:     root.masterMuted
            displayText: root.masterMuted ? "Muted" : Math.round(root.masterVolume * 100) + "%"
            fillColor:   root.masterMuted ? Qt.rgba(1,0.4,0.4,0.5)  : Services.Theme.accent
            labelColor:  root.masterMuted ? Qt.rgba(1,0.4,0.4,0.8)  : Services.Theme.accent
            btnBg:       root.masterMuted ? Qt.rgba(1,0.3,0.3,0.12) : "transparent"
            btnBorder:   root.masterMuted ? Qt.rgba(1,0.4,0.4,0.4)  : Qt.rgba(1,1,1,0.06)
            onMuteClicked:  root.toggleMasterMute()
            onValueChanged: function(v) { root.masterMuted = false; root.setMaster(v) }
        }

        RowDivider { Layout.fillWidth: true }

        // ── PCM Volume ────────────────────────────────────────────────────────
        ControlRow {
            Layout.fillWidth: true
            iconName:    root.pcmVolume > 0.6 ? "\uE44A" : root.pcmVolume > 0.1 ? "\uE44C" : "\uE458"
            label:       "PCM"
            sliderValue: root.pcmVolume
            maxValue:    1.0
            isMuted:     false
            displayText: Math.round(root.pcmVolume * 100) + "%"
            fillColor:   Qt.rgba(0.49, 0.75, 0.85, 0.85)
            labelColor:  Qt.rgba(0.49, 0.75, 0.85, 0.9)
            btnBg:       "transparent"
            btnBorder:   Qt.rgba(1,1,1,0.06)
            clickable:   false
            onMuteClicked:  {}
            onValueChanged: function(v) { root.setPCM(v) }
        }

        RowDivider { Layout.fillWidth: true }

        // ── Brightness ────────────────────────────────────────────────────────
        ControlRow {
            Layout.fillWidth: true
            iconName:    root.brightness > 0.5 ? "\uE472" : "\uE474"
            label:       "Brightness"
            sliderValue: root.brightness
            maxValue:    1.0
            isMuted:     false
            displayText: Math.round(root.brightness * 100) + "%"
            fillColor:   Qt.rgba(1, 0.85, 0.4, 0.85)
            labelColor:  Qt.rgba(1, 0.85, 0.4, 0.9)
            btnBg:       "transparent"
            btnBorder:   Qt.rgba(1,1,1,0.06)
            clickable:   false
            onMuteClicked:  {}
            onValueChanged: function(v) { root.setBrightness(v) }
        }

        RowDivider { Layout.fillWidth: true }

        // ── Mic ───────────────────────────────────────────────────────────────
        ControlRow {
            Layout.fillWidth: true
            iconName:    root.micMuted ? "\uE328" : root.micVolume > 0.3 ? "\uE326" : "\uE328"
            label:       "Mic"
            sliderValue: root.micMuted ? 0 : root.micVolume
            maxValue:    1.5
            isMuted:     root.micMuted
            displayText: root.micMuted ? "Muted" : Math.round(root.micVolume * 100) + "%"
            fillColor:   root.micMuted ? Qt.rgba(1,0.4,0.4,0.5)  : Qt.rgba(0.55, 0.68, 1.0, 0.85)
            labelColor:  root.micMuted ? Qt.rgba(1,0.4,0.4,0.8)  : Qt.rgba(0.55, 0.68, 1.0, 0.9)
            btnBg:       root.micMuted ? Qt.rgba(1,0.3,0.3,0.12) : "transparent"
            btnBorder:   root.micMuted ? Qt.rgba(1,0.4,0.4,0.4)  : Qt.rgba(1,1,1,0.06)
            onMuteClicked:  root.toggleMicMute()
            onValueChanged: function(v) { root.micMuted = false; root.setMicVolume(v) }
        }

        RowDivider { Layout.fillWidth: true }

        // ── Power Profile ─────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            PhosphorIcon {
                icon: root.profile === "Performance" ? "\uE2DE"
                    : root.profile === "Quiet"       ? "\uE2DA"
                    : "\uE472"
                size: 12; clr: Services.Theme.textMuted
            }

            Text {
                text: "Profile"
                font.family: Services.Theme.fontFamily; font.pixelSize: 10
                color: Services.Theme.textMuted
                Layout.fillWidth: true; leftPadding: 1
            }

            // Three-way toggle
            RowLayout {
                spacing: 3

                Repeater {
                    model: ["Quiet", "Balanced", "Performance"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int    index

                        readonly property bool active: root.profile === modelData
                        readonly property color activeColor: index === 0 ? Qt.rgba(0.4,0.7,1.0,0.9)
                                                           : index === 1 ? Services.Theme.accent
                                                           : Qt.rgba(1,0.55,0.3,0.9)

                        width: profileLbl.implicitWidth + 12; height: 22; radius: 5
                        color:        active ? Qt.rgba(activeColor.r, activeColor.g, activeColor.b, 0.15) : Qt.rgba(1,1,1,0.04)
                        border.color: active ? activeColor : Qt.rgba(1,1,1,0.08)
                        border.width: 1
                        Behavior on color        { ColorAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        Text {
                            id: profileLbl
                            anchors.centerIn: parent
                            text: modelData
                            font.family: Services.Theme.fontFamily; font.pixelSize: 9
                            font.weight: active ? 600 : 400
                            color: active ? activeColor : Services.Theme.textMuted
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: root.setProfile(modelData)
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    // ── Reusable components ───────────────────────────────────────────────────
    component RowDivider: Rectangle {
        height: 1
        color: Services.Theme.glassBorder
        Layout.topMargin: 8
        Layout.bottomMargin: 8
    }

    component ControlRow: ColumnLayout {
        id: cr
        spacing: 5

        property string iconName:    ""
        property string label:       ""
        property real   sliderValue: 0.5
        property real   maxValue:    1.0
        property bool   isMuted:     false
        property string displayText: ""
        property color  fillColor:   Services.Theme.accent
        property color  labelColor:  Services.Theme.accent
        property color  btnBg:       "transparent"
        property color  btnBorder:   Qt.rgba(1,1,1,0.06)
        property bool   clickable:   true

        signal muteClicked()
        signal valueChanged(real v)

        // Label row
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            // Icon / mute button
            Rectangle {
                id: iconBtn
                width: 26; height: 26; radius: 6
                color:        cr.btnBg
                border.color: cr.btnBorder
                border.width: 1
                Behavior on color        { ColorAnimation { duration: 130 } }
                Behavior on border.color { ColorAnimation { duration: 130 } }

                PhosphorIcon {
                    anchors.centerIn: parent
                    icon: cr.iconName
                    size: 12
                    clr: cr.isMuted ? Qt.rgba(1,0.42,0.42,0.85) : Services.Theme.textMuted
                    Behavior on clr { ColorAnimation { duration: 130 } }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled:     cr.clickable
                    hoverEnabled: true
                    cursorShape: cr.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked:   cr.muteClicked()
                    onEntered:   if (cr.clickable) iconBtn.color = Qt.lighter(cr.btnBg, 1.3)
                    onExited:    iconBtn.color = cr.btnBg
                }
            }

            Text {
                text: cr.label
                font.family: Services.Theme.fontFamily
                font.pixelSize: 10
                color: Services.Theme.textMuted
                Layout.fillWidth: true
                leftPadding: 7
            }

            Text {
                text: cr.displayText
                font.family: Services.Theme.fontFamily
                font.pixelSize: 10; font.weight: 600
                color: cr.labelColor
                Behavior on color { ColorAnimation { duration: 130 } }
            }
        }

        // Slider
        Item {
            Layout.fillWidth: true
            height: 16

            // Track
            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 3; radius: 2
                color: Qt.rgba(1,1,1,0.07)
            }

            // Fill
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(sThumb.width / 2,
                       Math.min((cr.sliderValue / cr.maxValue) * parent.width, parent.width))
                height: 3; radius: 2
                color: cr.fillColor
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // Thumb
            Rectangle {
                id: sThumb
                x: Math.max(0, Math.min(
                       (cr.sliderValue / cr.maxValue) * parent.width - width / 2,
                       parent.width - width))
                anchors.verticalCenter: parent.verticalCenter
                width: 13; height: 13; radius: 7
                color: cr.fillColor
                Behavior on color { ColorAnimation { duration: 150 } }
                Rectangle {
                    anchors.centerIn: parent
                    width: 4; height: 4; radius: 2
                    color: Qt.rgba(0,0,0,0.4)
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function calc(mx) {
                    return Math.max(0, Math.min(cr.maxValue, (mx / parent.width) * cr.maxValue))
                }
                onPressed:         function(e) { cr.valueChanged(calc(e.x)) }
                onPositionChanged: function(e) { if (pressed) cr.valueChanged(calc(e.x)) }
            }
        }
    }
}
