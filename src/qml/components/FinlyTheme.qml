pragma Singleton
import QtQuick

QtObject {
    id: theme

    property SystemPalette sysPalette: SystemPalette {
        colorGroup: SystemPalette.Active
    }

    readonly property color textColor: sysPalette.windowText
    readonly property color disabledTextColor: sysPalette.placeholderText
    readonly property color highlightColor: sysPalette.highlight
    readonly property color highlightedTextColor: sysPalette.highlightedText
    readonly property color positiveTextColor: "#16a34a"
    readonly property color negativeTextColor: "#dc2626"
    readonly property color neutralTextColor: "#d97706"
    readonly property color backgroundColor: sysPalette.window
    readonly property color cardColor: sysPalette.base
    readonly property color borderColor: Qt.rgba(sysPalette.windowText.r, sysPalette.windowText.g, sysPalette.windowText.b, 0.14)

    readonly property int smallSpacing: 4
    readonly property int mediumSpacing: 8
    readonly property int largeSpacing: 16
    readonly property int gridUnit: 18

    readonly property var iconSizes: ({
        small: 16,
        smallMedium: 22,
        medium: 32,
        large: 48
    })

    function icon(name, col) {
        if (!name || name.length === 0) return ""
        var c = (col !== undefined) ? col : textColor
        return "image://finlyicon/" + name + "?color=" + encodeURIComponent(c.toString())
    }
}
