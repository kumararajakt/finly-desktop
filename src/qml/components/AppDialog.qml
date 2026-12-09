import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: dlg

    property int preferredWidth: 460
    property bool showCloseButton: true
    property alias bodyContent: innerCol.data

    modal: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(preferredWidth, Overlay.overlay ? Overlay.overlay.width - 32 : preferredWidth)
    height: Math.min(implicitHeight, Overlay.overlay ? Overlay.overlay.height - 48 : 720)
    padding: FinlyTheme.largeSpacing

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            id: innerCol
            width: parent.width
            spacing: FinlyTheme.mediumSpacing
        }
    }
}
