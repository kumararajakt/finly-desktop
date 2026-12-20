import QtQuick
import QtQuick.Controls as Controls

Controls.ComboBox {
    id: control

    property string emptyItemText: ""
    property var labelFormatter: null

    function formatLabel(rawText) {
        if (labelFormatter) {
            return labelFormatter(rawText);
        }
        if ((rawText === "" || rawText === undefined || rawText === null) && emptyItemText.length > 0) {
            return emptyItemText;
        }
        return rawText !== undefined && rawText !== null ? String(rawText) : "";
    }

    displayText: formatLabel(currentText)

    delegate: Controls.ItemDelegate {
        required property int index

        width: ListView.view ? ListView.view.width : control.width
        text: control.count > 0 ? control.formatLabel(control.textAt(index)) : ""
        palette.text: control.palette.text
        palette.highlightedText: control.palette.highlightedText
        font.weight: control.currentIndex === index ? Font.DemiBold : Font.Normal
        highlighted: control.highlightedIndex === index
        hoverEnabled: control.hoverEnabled
    }
}
