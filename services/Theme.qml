pragma Singleton

import QtQuick

QtObject {
    readonly property color bg:          "#0d0f0e"
    readonly property color surface:     Qt.rgba(1, 1, 1, 0.04)
    readonly property color accent:      "#7d9e7d"
    readonly property color accentDim:   "#5a7a5a"
    readonly property color accentGlow:  Qt.rgba(0.49, 0.62, 0.49, 0.15)
    readonly property color text:        "#e8ede8"
    readonly property color textMuted:   "#8a9e8a"

    readonly property color glassBg:     Qt.rgba(1, 1, 1, 0.18)
    readonly property color glassBgDeep: Qt.rgba(0.078, 0.094, 0.086, 0.94)
    readonly property color glassBorder: Qt.rgba(1, 1, 1, 0.14)
    readonly property real  glassBlur:   10

    readonly property int radiusSm: 8
    readonly property int radiusMd: 16
    readonly property int radiusLg: 24

    readonly property int spacingXs: 4
    readonly property int spacingSm: 8
    readonly property int spacingMd: 16
    readonly property int spacingLg: 24
    readonly property int spacingXl: 32

    readonly property int durationFluid: 220

    readonly property string fontFamily: "Inter"
    readonly property int fontSizeSm:   11
    readonly property int fontSizeMd:   13
    readonly property int fontSizeLg:   16
    readonly property int fontSizeXl:   24
    readonly property int fontSizeXxl:  48
}
