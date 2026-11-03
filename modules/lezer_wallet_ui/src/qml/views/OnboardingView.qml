import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

Item {
    id: view
    property var store
    property string phrase: ""
    property string busyText: ""
    property string error: ""
    property int modeIndex: 0

    readonly property bool hasVault: store.lockState === "locked"

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 590)
        implicitHeight: setupColumn.implicitHeight + 40
        height: implicitHeight
        radius: 18
        color: Palette.panel
        border.color: Palette.border

        ColumnLayout {
            id: setupColumn
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Label { text: "SECURE SETUP"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
                Item { Layout.fillWidth: true }
                Label { text: view.store.snapshot ? view.store.snapshot.network_id : "LEZ"; color: Palette.muted; font.pixelSize: 10 }
            }
            Label {
                Layout.fillWidth: true
                color: Palette.ink
                font.pixelSize: 22
                font.bold: true
                font.family: "Avenir Next"
                wrapMode: Text.Wrap
                text: view.phrase.length ? "Back up your recovery phrase"
                     : view.hasVault ? "Welcome back" : "Your keys. Your custody."
            }
            Label {
                Layout.fillWidth: true
                color: Palette.muted
                font.pixelSize: 12
                wrapMode: Text.Wrap
                text: view.phrase.length ? "This is the only recovery copy. Store it somewhere private and offline."
                     : view.hasVault ? "Unlock your encrypted LEZ vault to continue."
                     : "Create a new wallet or restore an existing one. Your recovery phrase never leaves this device."
            }

            Rectangle {
                visible: view.phrase.length > 0
                Layout.fillWidth: true
                radius: 12
                color: "#201d18"
                border.color: "#6f5835"
                implicitHeight: phraseColumn.implicitHeight + 24
                ColumnLayout {
                    id: phraseColumn
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        color: Palette.amber
                        text: "Anyone with these 24 words can take your funds. Lezer cannot recover them for you."
                    }
                    TextAreaEntry {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 96
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        fontFamily: "Menlo"
                        text: view.phrase
                    }
                    CheckRow { id: savedBox; text: "I have written down my recovery phrase" }
                    ActionButton {
                        text: "Continue"
                        tone: "primary"
                        enabled: savedBox.checked
                        onClicked: { view.phrase = ""; view.store.refresh() }
                    }
                }
            }

            ColumnLayout {
                visible: view.phrase.length === 0
                Layout.fillWidth: true
                spacing: 10

                RowLayout {
                    visible: !view.hasVault
                    Layout.fillWidth: true
                    TabPill { text: "Create new"; selected: view.modeIndex === 0; onClicked: view.modeIndex = 0 }
                    TabPill { text: "Restore"; selected: view.modeIndex === 1; onClicked: view.modeIndex = 1 }
                }

                TextAreaEntry {
                    id: phraseInput
                    visible: !view.hasVault && view.modeIndex === 1
                    Layout.fillWidth: true
                    Layout.preferredHeight: 86
                    placeholderText: "Enter your 24-word recovery phrase"
                    wrapMode: TextEdit.Wrap
                }

                TextEntry {
                    id: pw
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    placeholderText: view.hasVault ? "Wallet password" : "Create a password (at least 8 characters)"
                    onAccepted: primary.clicked()
                }
                TextEntry {
                    id: pw2
                    visible: !view.hasVault
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    placeholderText: "Repeat password"
                    onAccepted: primary.clicked()
                }

                Label { visible: view.error.length > 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.red; text: view.error }
                Label { visible: view.busyText.length > 0; color: Palette.green; text: view.busyText }

                ActionButton {
                    id: primary
                    Layout.fillWidth: true
                    tone: "primary"
                    enabled: view.busyText.length === 0 && pw.text.length > 0
                    text: view.hasVault ? "Unlock wallet" : (view.modeIndex === 0 ? "Create wallet" : "Restore wallet")
                    onClicked: {
                        view.error = ""
                        if (view.hasVault) {
                            view.busyText = "Unlocking your vault…"
                            view.store.call({ op: "unlock", password: pw.text },
                                            function () { view.busyText = ""; pw.text = ""; view.store.refresh() },
                                            function (e) { view.busyText = ""; view.error = Fmt.errorText(e) })
                            return
                        }
                        if (pw.text.length < 8) { view.error = "Password must be at least 8 characters."; return }
                        if (pw.text !== pw2.text) { view.error = "Passwords do not match."; return }
                        if (view.modeIndex === 0) {
                            view.busyText = "Creating your encrypted wallet…"
                            view.store.call({ op: "init", password: pw.text }, function (r) {
                                view.busyText = ""; pw.text = ""; pw2.text = ""
                                view.phrase = r.recovery_phrase || ""
                            }, function (e) { view.busyText = ""; view.error = Fmt.errorText(e) })
                        } else {
                            view.busyText = "Restoring and scanning for accounts…"
                            view.store.runJob({ op: "restore", phrase: phraseInput.text, password: pw.text, discover_depth: 3 },
                                              "restore wallet", function (st) {
                                view.busyText = ""
                                if (st.state === "failed") view.error = Fmt.errorText(st.error)
                                else { phraseInput.text = ""; pw.text = ""; pw2.text = ""; view.store.refresh() }
                            })
                        }
                    }
                }
            }
        }
    }
}
