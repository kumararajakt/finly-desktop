import QtQuick

Image {
    id: iconItem

    property string iconName: ""
    property color color: FinlyTheme.textColor

    width: FinlyTheme.iconSizes.small
    height: FinlyTheme.iconSizes.small
    source: FinlyTheme.icon(iconName, color)
    sourceSize: Qt.size(width, height)
    fillMode: Image.PreserveAspectFit
    smooth: true
}
