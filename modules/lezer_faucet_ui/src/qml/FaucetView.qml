pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "controls"
import "Palette.js" as Palette

Rectangle {
    id: root
    implicitWidth: 760
    implicitHeight: 620
    color: Palette.canvas

    property string status: ""
    property string error: ""
    property string currentBalance: "—"
    property string networkId: "checking"
    property string faucetProgramId: ""
    property bool faucetUnavailable: false

    function displayLez(atomic) {
        var s = String(atomic || "0").replace(/^0+(?=\d)/, "")
        if (!/^\d+$/.test(s)) return s
        while (s.length <= 9) s = "0" + s
        var whole = s.slice(0, s.length - 9)
        var fraction = s.slice(s.length - 9).replace(/0+$/, "")
        return fraction.length ? whole + "." + fraction : whole
    }

    function refreshNetwork() {
        wallet.getStatus(function (s) {
            var next = s && s.network_id ? s.network_id : "unknown"
            root.networkId = next
            root.faucetProgramId = s && s.faucet_program_id ? s.faucet_program_id : ""
            root.faucetUnavailable = !root.faucetProgramId.length && !(s && s.busy)
        })
    }

    function refreshSelectedBalance() {
        if (wallet.sessionToken === "" || recipientBox.currentText.length === 0) return
        wallet.getBalance(recipientBox.currentText, function (b) {
            if (b && b.balance !== undefined) root.currentBalance = root.displayLez(b.balance) + " LEZ"
        })
    }

    Component.onCompleted: refreshNetwork()

    LezerProvider {
        id: wallet
        displayName: "Lezer Faucet"
        onConnected: (accounts) => {
            root.error = ""
            root.status = ""
            recipientBox.model = accounts.filter(function (a) { return a.indexOf("Public/") === 0 })
            root.refreshSelectedBalance()
            root.refreshNetwork()
        }
        onProposalResolved: (receipt) => {
            root.error = ""
            root.faucetUnavailable = false
            root.status = receipt.status.state === "included"
                ? "Dispensed 50 LEZ in block #" + receipt.status.block_id + " (tx " + receipt.tx_hash.slice(0, 16) + "…)."
                : "Claim submitted (tx " + receipt.tx_hash.slice(0, 16) + "…), waiting for inclusion."
            root.refreshSelectedBalance()
        }
        onFailed: (code, message) => {
            root.status = ""
            var lower = String(message).toLowerCase()
            if (code === "LZR-6005" || lower.indexOf("lezer_faucet") >= 0 && lower.indexOf("not deployed") >= 0) {
                root.faucetUnavailable = true
                root.error = ""
                return
            }
            if (lower.indexOf("already claimed") >= 0 || lower.indexOf("rate limit") >= 0) {
                root.error = "Rate limit (" + code + "): this account has already claimed its 50 LEZ allocation. Select another public account."
            } else {
                root.error = code + ": " + message
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 18

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 42
                radius: 14
                color: Palette.accentSoft
                border.color: "#77513a"
                Label { anchors.centerIn: parent; text: "↗"; color: Palette.accent; font.pixelSize: 20; font.bold: true }
            }
            ColumnLayout {
                spacing: 1
                Label { text: "LEZER  /  ZONE TOOLS"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
                Label { text: "LEZ faucet"; color: Palette.ink; font.pixelSize: 22; font.bold: true; font.family: "Avenir Next" }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: networkText.implicitWidth + 26
                Layout.preferredHeight: 34
                radius: 17
                color: "#111923"
                border.color: Palette.border
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 7
                    Rectangle { Layout.preferredWidth: 7; Layout.preferredHeight: 7; radius: 4; color: root.faucetUnavailable ? Palette.amber : Palette.green }
                    Label { id: networkText; text: root.networkId; color: Palette.muted; font.pixelSize: 11 }
                }
            }
        }

        Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#9aa0a6"
            text: "Request the faucet drip configured for your active zone. Claims go to a public account, require wallet approval, and are rate-limited on chain."
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            radius: 16
            border.color: "#52402f"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#30231d" }
                GradientStop { position: 0.58; color: "#1b2025" }
                GradientStop { position: 1.0; color: "#151d26" }
            }
            RowLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 18
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Label { text: root.faucetUnavailable ? "LOCALNET REFERENCE DRIP" : "FAUCET DRIP"; color: "#d0ab8a"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.2 }
                    RowLayout {
                        spacing: 10
                        Label { text: "50"; color: Palette.ink; font.pixelSize: 42; font.bold: true; font.family: "Avenir Next" }
                        Label { text: "LEZ"; color: Palette.accent; font.pixelSize: 17; font.bold: true }
                    }
                    Label {
                        text: root.faucetUnavailable ? "50 LEZ is the localnet program amount; it is not available on this zone." : "50,000,000,000 atomic units  /  one claim per account"
                        color: Palette.muted
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
                Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: "#514239" }
                ColumnLayout {
                    Layout.preferredWidth: 205
                    spacing: 7
                    Label { text: "RECIPIENT BALANCE"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.1 }
                    Label { text: root.currentBalance; color: Palette.ink; font.pixelSize: 19; font.bold: true }
                    Label {
                        text: wallet.sessionToken.length ? "Live balance from the selected public account" : "Connect to look up an account balance"
                        color: "#9ca8b5"
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
            }
        }

        ColumnLayout {
            visible: wallet.sessionToken !== ""
            Layout.fillWidth: true
            spacing: 9

            RowLayout {
                Layout.fillWidth: true
                Label { text: "Choose a public recipient"; color: Palette.ink; font.pixelSize: 15; font.bold: true; font.family: "Avenir Next" }
                Item { Layout.fillWidth: true }
                ActionButton {
                    id: refreshButton
                    text: "Refresh balance"
                    compact: true
                    enabled: !wallet.busy && recipientBox.currentText.length > 0
                    onClicked: root.refreshSelectedBalance()
                }
            }
            AccountPicker {
                id: recipientBox
                model: []
                onActivated: root.refreshSelectedBalance()
                onCurrentTextChanged: root.refreshSelectedBalance()
            }

            ActionButton {
                id: claimButton
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                text: wallet.busy ? "Waiting for wallet approval…" : "Claim 50 LEZ"
                tone: "primary"
                enabled: !wallet.busy && !root.faucetUnavailable && recipientBox.currentText.length > 0
                onClicked: {
                    root.error = ""
                    root.status = "Review and approve the faucet claim in Lezer Wallet."
                    wallet.propose({ kind: "faucet_claim", recipient: recipientBox.currentText })
                }
            }
        }

        Rectangle {
            visible: root.faucetUnavailable
            Layout.fillWidth: true
            radius: 12
            color: "#2a2117"
            border.color: "#745533"
            implicitHeight: unavailableText.implicitHeight + 24
            ColumnLayout {
                id: unavailableText
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4
                Label {
                    text: "Unavailable on " + root.networkId
                    color: Palette.amber
                    font.pixelSize: 12
                    font.bold: true
                }
                Label {
                    Layout.fillWidth: true
                    text: "This package has a localnet faucet deployment only. No transaction was submitted. Testnet LEZ requires the faucet program to be deployed and its treasury funded on testnet."
                    color: "#dec8a4"
                    wrapMode: Text.Wrap
                    font.pixelSize: 11
                }
            }
        }

        ActionButton {
            id: connectButton
            Layout.fillWidth: true
            visible: wallet.sessionToken === "" && !root.faucetUnavailable
            text: wallet.busy ? "Waiting for wallet…" : "Connect Lezer Wallet"
            tone: "primary"
            enabled: !wallet.busy
            onClicked: wallet.connect()
        }

        Rectangle {
            visible: root.status.length > 0
            Layout.fillWidth: true
            radius: 10
            color: "#14251f"
            border.color: "#315542"
            implicitHeight: statusLabel.implicitHeight + 20
            Label { id: statusLabel; anchors.fill: parent; anchors.margins: 10; text: root.status; color: Palette.green; wrapMode: Text.Wrap; font.pixelSize: 11 }
        }
        Rectangle {
            visible: root.error.length > 0
            Layout.fillWidth: true
            radius: 10
            color: "#2a1719"
            border.color: "#69383b"
            implicitHeight: errorLabel.implicitHeight + 20
            Label { id: errorLabel; anchors.fill: parent; anchors.margins: 10; text: root.error; color: Palette.red; wrapMode: Text.Wrap; font.pixelSize: 11 }
        }
        Item { Layout.fillHeight: true }
    }
}
