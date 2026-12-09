import QtQuick
import QtQuick.Controls

Frame {
    id: card

    property bool showClickFeedback: false
    signal clicked()

    padding: FinlyTheme.largeSpacing

    background: Rectangle {
        radius: 8
        color: FinlyTheme.cardColor
        border.color: FinlyTheme.borderColor
        border.width: 1

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: FinlyTheme.highlightColor
            opacity: card.showClickFeedback && hoverArea.containsMouse ? 0.06 : 0.0
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        enabled: card.showClickFeedback
        hoverEnabled: card.showClickFeedback
        cursorShape: card.showClickFeedback ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: card.clicked()
    }
}
