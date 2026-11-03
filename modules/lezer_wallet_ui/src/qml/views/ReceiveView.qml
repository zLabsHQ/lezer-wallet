pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

// Public accounts receive at their id; private accounts at a lezer:priv1… receive address
// (nullifier + ML-KEM viewing key). Incoming private funds appear after "Sync private".
Item {
    id: view
    property var store
    property string address: ""

    readonly property var account: view.store.accounts[accountPicker.currentIndex] || null

    function load() {
        address = ""
        if (!account) return
        if (account.kind === "public") { address = account.account_id; return }
        store.call({ op: "receive_address", account: account.account_id }, function (k) { view.address = k.receive_address })
    }

    ColumnLayout {
        width: Math.min(parent.width, 680)
        spacing: 12
        Label { text: "RECEIVE"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
        Label { text: "Your addresses"; color: Palette.ink; font.pixelSize: 19; font.bold: true; font.family: "Avenir Next" }
        AccountPicker {
            id: accountPicker
            Layout.fillWidth: true
            model: view.store.accounts.map(function (a) {
                return (a.kind === "private" ? "Private  /  " : "Public  /  ") + Fmt.label(a) + "  /  " + Fmt.shortId(a.account_id)
            })
            onCurrentIndexChanged: view.load()
            Component.onCompleted: view.load()
        }
        Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.muted
            text: view.account && view.account.kind === "private"
                  ? "Share this private receive address. Senders cannot see your balance or your other activity."
                  : "Share this public address. Everything sent to it is visible on chain."
        }
        TextAreaEntry {
            id: addr
            Layout.fillWidth: true
            Layout.preferredHeight: 110
            readOnly: true
            wrapMode: TextEdit.WrapAnywhere
            fontFamily: "Menlo"
            text: view.address
            placeholderText: "Select an account to show its receive address"
        }
        ActionButton {
            text: "Copy address"
            tone: "primary"
            enabled: view.address.length > 0
            onClicked: addr.copyAll()
        }
    }
}
