import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Palette.js" as Palette
import "controls"

// LP-0021 testimonial mini-app: an ordinary dApp that uses the Lezer wallet through
// LezerProvider. The wallet shows the approval sheet; this module never sees keys.
Rectangle {
    id: root
    implicitWidth: 760
    implicitHeight: 560
    color: Palette.canvas

    property string status: ""
    property string error: ""

    LezerProvider {
        id: wallet
        displayName: "Lezer Testimonials"
        onConnected: (accounts) => {
            root.error = ""
            root.status = "Connected. Choose the public account to publish from."
            authorBox.model = accounts.filter(function (a) { return a.indexOf("Public/") === 0 })
        }
        onProposalResolved: (receipt) => {
            root.error = ""
            root.status = receipt.status.state === "included"
                ? "Published on chain in block #" + receipt.status.block_id + " (tx " + receipt.tx_hash.slice(0, 16) + "…). Thank you!"
                : "Submitted (tx " + receipt.tx_hash.slice(0, 16) + "…), waiting for inclusion."
            textInput.text = ""
        }
        onFailed: (code, message) => { root.status = ""; root.error = code + ": " + message }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 42
                radius: 14
                color: Palette.accentSoft
                border.color: "#77513a"
                Label { anchors.centerIn: parent; text: "“"; color: Palette.accent; font.pixelSize: 22; font.bold: true }
            }
            ColumnLayout {
                spacing: 1
                Label { text: "LEZER  /  COMMUNITY"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
                Label { text: "Testimonials"; color: Palette.ink; font.pixelSize: 22; font.bold: true; font.family: "Avenir Next" }
            }
        }
        Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#9aa0a6"
            text: "Share feedback on the Logos Execution Zone. Testimonials are public and permanent, and are linked to the public account you choose."
        }
        Label {
            Layout.fillWidth: true
            visible: wallet.sessionToken === ""
            text: "Connection and signing approvals appear in the trusted Lezer Wallet panel, not as a popup over this app."
            color: Palette.muted
            wrapMode: Text.Wrap
            font.pixelSize: 11
        }

        ActionButton {
            visible: wallet.sessionToken === ""
            text: wallet.busy ? "Waiting for wallet approval…" : "Connect wallet"
            tone: "primary"
            enabled: !wallet.busy
            onClicked: {
                root.error = ""
                root.status = "Connection request sent. Switch to Lezer Wallet and approve it there."
                wallet.connect()
            }
        }

        Label {
            visible: wallet.sessionToken === "" && wallet.busy
            Layout.fillWidth: true
            text: "Connection approvals appear in the trusted Lezer Wallet panel, not inside this testimonial app."
            color: Palette.amber
            wrapMode: Text.Wrap
            font.pixelSize: 11
        }

        ColumnLayout {
            visible: wallet.sessionToken !== ""
            Layout.fillWidth: true
            spacing: 10

            Label { text: "PUBLISH AS"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
            AccountPicker { id: authorBox; Layout.fillWidth: true; model: [] }
            TextEntry { id: usernameInput; Layout.fillWidth: true; placeholderText: "Display name (optional, public)"; maximumLength: 64 }
            TextAreaEntry {
                id: textInput
                Layout.fillWidth: true
                Layout.preferredHeight: 150
                placeholderText: "What do you think of Lezer?"
                wrapMode: TextEdit.Wrap
            }
            Label { text: textInput.text.length + " / 1024"; color: textInput.text.length > 1024 ? Palette.red : Palette.muted; font.pixelSize: 10 }
            ActionButton {
                text: wallet.busy ? "Waiting for wallet approval…" : "Review testimonial"
                tone: "primary"
                Layout.preferredWidth: 190
                enabled: !wallet.busy && authorBox.currentText.length > 0 && textInput.text.trim().length > 0 && textInput.text.length <= 1024
                onClicked: {
                    root.error = ""
                    root.status = "Request sent. Review the public transaction in Lezer Wallet."
                    wallet.propose({ kind: "submit_testimonial", author: authorBox.currentText, username: usernameInput.text.trim(), text: textInput.text.trim() })
                }
            }
        }

        Rectangle {
            visible: root.status.length > 0
            Layout.fillWidth: true
            radius: 10
            color: "#14251f"
            border.color: "#315542"
            implicitHeight: statusText.implicitHeight + 20
            Label { id: statusText; anchors.fill: parent; anchors.margins: 10; text: root.status; color: Palette.green; wrapMode: Text.Wrap; font.pixelSize: 11 }
        }
        Rectangle {
            visible: root.error.length > 0
            Layout.fillWidth: true
            radius: 10
            color: "#2a1719"
            border.color: "#69383b"
            implicitHeight: errorText.implicitHeight + 20
            Label { id: errorText; anchors.fill: parent; anchors.margins: 10; text: root.error; color: Palette.red; wrapMode: Text.Wrap; font.pixelSize: 11 }
        }
        Item { Layout.fillHeight: true }
    }
}
