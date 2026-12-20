import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

AppDialog {
    id: dialog

    title: qsTr("Welcome to Finly")
    standardButtons: Dialog.NoButton
    closePolicy: Popup.NoAutoClose
    preferredWidth: 420

    property string selectedCountry: "India"
    property var detectedCurrency: SettingsMgr.currencyForCountry(selectedCountry)

    onOpened: {
        nameField.text = ""
        selectedCountry = "India"
        countryCombo.currentIndex = 0
        nameField.forceActiveFocus()
    }

    bodyContent: [
        Label {
            Layout.fillWidth: true
            text: qsTr("Let's personalize your workspace. Tell us your name and country to configure your local currency.")
            wrapMode: Text.WordWrap
            opacity: 0.75
        },

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: FinlyTheme.mediumSpacing
            rowSpacing: FinlyTheme.mediumSpacing

            Label { text: qsTr("Your Name:") }
            TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("e.g. John Doe")
            }

            Label { text: qsTr("Country:") }
            AppComboBox {
                id: countryCombo
                Layout.fillWidth: true
                textRole: "label"
                valueRole: "country"
                model: SettingsMgr.countries.map(function(c) {
                    return {
                        country: c.country,
                        label: c.country + " (" + c.currencyCode + " · " + c.symbol + ")"
                    }
                })
                onActivated: {
                    dialog.selectedCountry = currentValue
                    dialog.detectedCurrency = SettingsMgr.currencyForCountry(dialog.selectedCountry)
                }
            }
        },

        Button {
            Layout.fillWidth: true
            text: qsTr("Get Started")
            icon.source: FinlyTheme.icon("dialog-ok-apply")
            highlighted: true
            enabled: nameField.text.trim().length > 0
            onClicked: {
                SettingsMgr.saveProfile(
                    nameField.text.trim(),
                    dialog.selectedCountry,
                    dialog.detectedCurrency.currencyCode,
                    dialog.detectedCurrency.symbol
                )
                dialog.close()
            }
        }
    ]
}
