import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components/base"
import "../../services" as Services

Item {
    id: root
    anchors.fill: parent

    signal taskCompleted()

    property var    todos:     []
    property bool   addMode:   false
    property string newText:   ""

    Component.onCompleted: loadProc.running = true

    function saveTodos() {
        var json = JSON.stringify(root.todos)
        json = json.replace(/'/g, "'\\''")
        saveProc.command = ["sh", "-c",
            "mkdir -p ~/.local/share/null-qs && printf '%s' '" + json + "' > ~/.local/share/null-qs/todos.json"
        ]
        saveProc.running = true
    }

    function addTodo(text) {
        if (text.trim() === "") return
        var t = root.todos.slice()
        t.push({ id: Date.now(), text: text.trim(), done: false })
        root.todos = t
        todoInput.text = ""
        root.newText   = ""
        root.addMode   = false
        saveTodos()
    }

    function toggleTodo(id) {
        var wasUndone = root.todos.filter(function(i) { return i.id === id })[0]
        var nowDone   = wasUndone && !wasUndone.done
        var toggled = root.todos.map(function(item) {
            return item.id === id ? { id: item.id, text: item.text, done: !item.done } : item
        })
        toggled.sort(function(a, b) { return (a.done === b.done) ? 0 : a.done ? 1 : -1 })
        root.todos = toggled
        if (nowDone) root.taskCompleted()
        saveTodos()
    }

    function deleteTodo(id) {
        root.todos = root.todos.filter(function(item) { return item.id !== id })
        saveTodos()
    }

    function clearDone() {
        root.todos = root.todos.filter(function(item) { return !item.done })
        saveTodos()
    }

    Process {
        id: loadProc
        command: ["sh", "-c", "cat ~/.local/share/null-qs/todos.json 2>/dev/null || echo '[]'"]
        stdout: SplitParser {
            onRead: function(line) {
                try {
                    var parsed = JSON.parse(line)
                    if (Array.isArray(parsed)) {
                        parsed.sort(function(a, b) { return (a.done === b.done) ? 0 : a.done ? 1 : -1 })
                        root.todos = parsed
                    }
                } catch(e) { root.todos = [] }
            }
        }
    }
    Process { id: saveProc }

    readonly property int doneCount:    todos.filter(function(t) { return t.done  }).length
    readonly property int pendingCount: todos.filter(function(t) { return !t.done }).length

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Services.Theme.spacingMd
        spacing: 6

        // ── Header ────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "TO-DO"
                font.family: Services.Theme.fontFamily
                font.pixelSize: 8; font.weight: 700; font.letterSpacing: 1.4
                color: Services.Theme.textMuted
            }

            Rectangle {
                visible: root.pendingCount > 0
                width: pendingLabel.implicitWidth + 8; height: 14; radius: 4
                color: Services.Theme.accentGlow
                border.color: Services.Theme.accent; border.width: 1
                Text {
                    id: pendingLabel
                    anchors.centerIn: parent
                    text: root.pendingCount
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 8; font.weight: 600
                    color: Services.Theme.accent
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: root.doneCount > 0
                width: clearLbl.implicitWidth + 10; height: 18; radius: 5
                color: clearHov.containsMouse ? Qt.rgba(1,1,1,0.07) : "transparent"
                border.color: Qt.rgba(1,1,1,0.08); border.width: 1
                Text {
                    id: clearLbl
                    anchors.centerIn: parent
                    text: "Clear " + root.doneCount + " done"
                    font.family: Services.Theme.fontFamily
                    font.pixelSize: 8
                    color: Services.Theme.textMuted
                }
                MouseArea {
                    id: clearHov; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.clearDone()
                }
            }

            Rectangle {
                width: 22; height: 22; radius: 6
                color: addHov.containsMouse ? Services.Theme.accentGlow : "transparent"
                border.color: root.addMode ? Services.Theme.accent
                            : addHov.containsMouse ? Services.Theme.accent : Qt.rgba(1,1,1,0.08)
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 120 } }
                PhosphorIcon {
                    anchors.centerIn: parent
                    icon: root.addMode ? "\uE4F6" : "\uE2F8"
                    size: 11
                    clr: root.addMode ? Services.Theme.accent : Services.Theme.textMuted
                }
                MouseArea {
                    id: addHov; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.addMode = !root.addMode
                        if (root.addMode) Qt.callLater(function() { todoInput.forceActiveFocus() })
                        else { root.newText = ""; todoInput.text = "" }
                    }
                }
            }
        }

        // ── Add input ─────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            visible: root.addMode
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                height: 30
                radius: Services.Theme.radiusSm
                color: Qt.rgba(1,1,1,0.05)
                border.color: todoInput.activeFocus ? Services.Theme.accent : Qt.rgba(1,1,1,0.10)
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                    spacing: 6

                    TextInput {
                        id: todoInput
                        Layout.fillWidth: true
                        font.family: Services.Theme.fontFamily
                        font.pixelSize: 11
                        color: Services.Theme.text
                        selectionColor: Qt.rgba(0.49,0.62,0.49,0.35)
                        selectedTextColor: Services.Theme.text
                        onTextChanged: root.newText = text
                        Keys.onReturnPressed: root.addTodo(text)
                        Keys.onEscapePressed: { root.addMode = false; root.newText = ""; todoInput.text = "" }

                        Text {
                            anchors.fill: parent
                            text: "Add a task…"
                            font.family: Services.Theme.fontFamily
                            font.pixelSize: 11
                            color: Qt.rgba(1,1,1,0.18)
                            visible: !todoInput.activeFocus && todoInput.text === ""
                        }
                    }
                }
            }

            Rectangle {
                width: 30; height: 30; radius: Services.Theme.radiusSm
                color: confHov.containsMouse ? Services.Theme.accentGlow : Qt.rgba(1,1,1,0.04)
                border.color: confHov.containsMouse ? Services.Theme.accent : Qt.rgba(1,1,1,0.08)
                border.width: 1
                PhosphorIcon { anchors.centerIn: parent; icon: "\uE182"; size: 11; clr: Services.Theme.accent }
                MouseArea {
                    id: confHov; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.addTodo(root.newText)
                }
            }
        }

        // ── List ──────────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.centerIn: parent
                text: "Nothing to do  ✓"
                font.family: Services.Theme.fontFamily
                font.pixelSize: 10
                color: Services.Theme.textMuted; opacity: 0.35
                visible: root.todos.length === 0
            }

            Flickable {
                anchors.fill: parent
                contentHeight: todoCol.implicitHeight
                clip: true
                visible: root.todos.length > 0

                ColumnLayout {
                    id: todoCol
                    width: parent.width
                    spacing: 3

                    Repeater {
                        model: root.todos
                        delegate: Rectangle {
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            height: 30
                            radius: 6
                            color: rowHov.containsMouse
                                   ? (modelData.done ? Qt.rgba(1,1,1,0.04) : Qt.rgba(1,1,1,0.06))
                                   : (modelData.done ? Qt.rgba(1,1,1,0.02) : Qt.rgba(1,1,1,0.04))
                            border.color: modelData.done ? Qt.rgba(1,1,1,0.05) : Qt.rgba(1,1,1,0.09)
                            border.width: 1
                            Behavior on color        { ColorAnimation { duration: 100 } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 8; rightMargin: 6 }
                                spacing: 8

                                Rectangle {
                                    width: 14; height: 14; radius: 4
                                    color: modelData.done ? Services.Theme.accentGlow : "transparent"
                                    border.color: modelData.done ? Services.Theme.accent : Qt.rgba(1,1,1,0.25)
                                    border.width: 1
                                    Behavior on color        { ColorAnimation { duration: 120 } }
                                    Behavior on border.color { ColorAnimation { duration: 120 } }
                                    PhosphorIcon {
                                        anchors.centerIn: parent
                                        icon: "\uE182"; size: 9; clr: Services.Theme.accent
                                        opacity: modelData.done ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: 120 } }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.toggleTodo(modelData.id)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.text
                                    font.family: Services.Theme.fontFamily
                                    font.pixelSize: 11
                                    font.strikeout: modelData.done
                                    color: modelData.done ? Qt.rgba(1,1,1,0.28) : Services.Theme.text
                                    elide: Text.ElideRight
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }

                                Rectangle {
                                    width: 18; height: 18; radius: 4
                                    color: delHov.containsMouse ? Qt.rgba(1,0.3,0.3,0.15) : "transparent"
                                    border.color: delHov.containsMouse ? Qt.rgba(1,0.4,0.4,0.3) : "transparent"
                                    border.width: 1
                                    opacity: rowHov.containsMouse ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 100 } }
                                    Behavior on color   { ColorAnimation  { duration: 100 } }
                                    PhosphorIcon {
                                        anchors.centerIn: parent
                                        icon: "\uE4F6"; size: 9; clr: Qt.rgba(1,0.45,0.45,0.7)
                                    }
                                    MouseArea {
                                        id: delHov; anchors.fill: parent
                                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.deleteTodo(modelData.id)
                                    }
                                }
                            }

                            MouseArea {
                                id: rowHov; anchors.fill: parent
                                hoverEnabled: true; acceptedButtons: Qt.NoButton
                            }
                        }
                    }
                }
            }
        }
    }
}
