pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

// Send native tokens. The privacy mode follows from the accounts:
// public→public, public→private (shield), private→public (deshield), private→private.
Item {
    id: view
    property var store
    property string status: ""
    property string error: ""
    property bool confirming: false

    readonly property var fromAccount: view.store.accounts[fromPicker.currentIndex] || null
    readonly property string toText: toField.text.trim()
    readonly property string mode: {
        if (!fromAccount || !toText.length) return ""
        var fp = fromAccount.kind === "private"
        var tp = toText.indexOf("Private/") === 0 || toText.indexOf("lezer:priv1") === 0
        return fp ? (tp ? "private" : "deshielded") : (tp ? "shielded" : "public")
    }
    readonly property string atomic: Fmt.toAtomic(amountField.text)

    ColumnLayout {
        width: Math.min(parent.width, 640)
        spacing: 10

        Label { text: "FROM ACCOUNT"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
        AccountPicker {
            id: fromPicker
            Layout.fillWidth: true
            model: view.store.accounts.map(function (a) {
                return (a.kind === "private" ? "Private  /  " : "Public  /  ") + Fmt.label(a) + "  /  " + Fmt.shortId(a.account_id)
            })
        }

        Label { text: "RECIPIENT"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
        TextEntry { id: toField; Layout.fillWidth: true; placeholderText: "Public/…, Private/… or lezer:priv1…" }
        RowLayout {
            Repeater {
                model: view.store.accounts
                delegate: ActionButton {
                    required property var modelData
                    visible: !view.fromAccount || modelData.account_id !== view.fromAccount.account_id
                    text: "Send to " + Fmt.label(modelData)
                    compact: true
                    onClicked: toField.text = modelData.account_id
                }
            }
        }

        Label { text: "AMOUNT"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1 }
        TextEntry { id: amountField; Layout.fillWidth: true; placeholderText: "0.0"; inputMethodHints: Qt.ImhFormattedNumbersOnly }

        Label {
            visible: view.mode.length > 0
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.amber
            text: view.mode === "public" ? "Public transfer: sender, recipient and amount are visible on chain."
                : view.mode === "shielded" ? "Shielding: your public sender and the amount are visible; the recipient stays private. A proof is generated on this device (minutes)."
                : view.mode === "deshielded" ? "Deshielding: the amount and the public recipient become visible. A proof is generated on this device (minutes)."
                : "Private transfer: nothing about this transfer is visible on chain. A proof is generated on this device (minutes)."
        }

        Label { visible: view.error.length > 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.red; text: view.error }
        Label { visible: view.status.length > 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.green; text: view.status }

        ActionButton {
            Layout.preferredWidth: 170
            text: "Review & send"
            tone: "primary"
            enabled: view.fromAccount && view.toText.length > 0 && view.atomic.length > 0 && !view.store.inFlight
            onClicked: view.confirming = true
        }
    }

    Rectangle {
        visible: view.confirming
        anchors.fill: parent
        z: 10
        color: "#d9080b10"
        MouseArea { anchors.fill: parent; onClicked: view.confirming = false }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 36, 520)
            height: confirmColumn.implicitHeight + 36
            radius: 18
            color: "#111821"
            border.color: Palette.border
            MouseArea {
                anchors.fill: parent
                onClicked: (mouseEvent) => { mouseEvent.accepted = true }
            }
            ColumnLayout {
                id: confirmColumn
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12
                Label { text: "Review transfer"; color: Palette.ink; font.pixelSize: 20; font.bold: true; font.family: "Avenir Next" }
                Label { text: "You are sending " + Fmt.toDisplay(view.atomic) + " LEZ"; color: Palette.accent; font.pixelSize: 16; font.bold: true }
                Label {
                    Layout.fillWidth: true
                    text: "From  " + (view.fromAccount ? view.fromAccount.account_id : "") + "\nTo  " + view.toText + "\nMode  " + view.mode
                    color: Palette.muted
                    font.pixelSize: 11
                    font.family: "Menlo"
                    wrapMode: Text.WrapAnywhere
                }
                Label {
                    Layout.fillWidth: true
                    visible: view.mode !== "public"
                    text: "Private transfers require a local proof and may take several minutes."
                    color: Palette.amber
                    wrapMode: Text.Wrap
                    font.pixelSize: 11
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    ActionButton { text: "Cancel"; compact: true; onClicked: view.confirming = false }
                    ActionButton {
                        text: "Confirm send"
                        tone: "primary"
                        compact: true
                        enabled: !view.store.inFlight
                        onClicked: {
                            view.confirming = false
                            view.error = ""
                            view.status = "Submitted to the wallet…"
                            view.store.runJob({ op: "send", from: view.fromAccount.account_id, to: view.toText, amount: view.atomic },
                                "send", function (st) {
                                    if (st.state === "failed") { view.status = ""; view.error = Fmt.errorText(st.error); return }
                                    var r = st.result
                                    view.status = r.status.state === "included"
                                        ? "Included in block #" + r.status.block_id + " — tx " + r.tx_hash
                                        : "Submitted, not yet included — tx " + r.tx_hash
                                    amountField.text = ""
                                })
                        }
                    }
                }
            }
        }
    }
}
