pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property bool active: false

    function lock()   { active = true  }
    function unlock() { active = false }
}
