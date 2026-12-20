pragma Singleton
import QtQuick

QtObject {
    id: theme

    property string mode: "auto" // "auto" | "light" | "dark"

    property SystemPalette sysPalette: SystemPalette {
        colorGroup: SystemPalette.Active
    }

    readonly property bool isDark: mode === "dark"
        || (mode === "auto" && (sysPalette.window.r * 0.299 + sysPalette.window.g * 0.587 + sysPalette.window.b * 0.114) < 0.5)

    readonly property color textColor: mode === "dark" ? "#f1f5f9"
        : (mode === "light" ? "#111827" : sysPalette.windowText)
    readonly property color disabledTextColor: mode === "dark" ? "#94a3b8"
        : (mode === "light" ? "#6b7280" : sysPalette.placeholderText)
    readonly property color highlightColor: mode === "dark" ? "#3b82f6"
        : (mode === "light" ? "#2563eb" : sysPalette.highlight)
    readonly property color highlightedTextColor: mode === "auto" ? sysPalette.highlightedText : "#ffffff"
    readonly property color positiveTextColor: isDark ? "#22c55e" : "#16a34a"
    readonly property color negativeTextColor: isDark ? "#f87171" : "#dc2626"
    readonly property color neutralTextColor: isDark ? "#fbbf24" : "#d97706"
    readonly property color backgroundColor: mode === "dark" ? "#14161a"
        : (mode === "light" ? "#f3f4f6" : sysPalette.window)
    readonly property color cardColor: mode === "dark" ? "#1d2026"
        : (mode === "light" ? "#ffffff" : sysPalette.base)
    readonly property color buttonColor: mode === "dark" ? "#262a33"
        : (mode === "light" ? "#e5e7eb" : sysPalette.button)
    readonly property color borderColor: mode === "dark" ? Qt.rgba(1, 1, 1, 0.12)
        : (mode === "light" ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(sysPalette.windowText.r, sysPalette.windowText.g, sysPalette.windowText.b, 0.14))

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
