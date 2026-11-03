pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

// A Basecamp module asks to connect. The origin is the host-authenticated module name;
// the display name is self-declared by the dApp and shown as secondary information.
Rectangle {
    id: sheet
    property var request
    property var store
    property var selected: ({})
    property var privateRead: ({})
    readonly property string activeRequestId: request ? request.request_id : ""
    color: "#cc000000"

    onActiveRequestIdChanged: { selected = ({}); privateRead = ({}) }
    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 560); radius: 16; color: Palette.panel; border.color: Palette.border
        implicitHeight: col.implicitHeight + 32
        height: implicitHeight
        ColumnLayout {
            id: col
            anchors.fill: parent; anchors.margins: 16; spacing: 10
            Label { text: "Connection request"; color: Palette.ink; font.pixelSize: 19; font.bold: true; font.family: "Avenir Next" }
            Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.ink
                text: sheet.request ? "Module “" + sheet.request.summary_json.dapp_origin + "” (calls itself “" + sheet.request.dapp_name + "”) wants to see the accounts you choose and propose transactions for your approval." : ""
            }
            Label { text: "Choose accounts to share"; color: Palette.muted; font.pixelSize: 11; font.bold: true }
            Repeater {
                model: sheet.store.accounts
                RowLayout {
                    id: accountRow
                    required property var modelData
                    Layout.fillWidth: true
                    CheckRow {
                        Layout.fillWidth: true
                        text: (accountRow.modelData.kind === "private" ? "Private  /  " : "Public  /  ") + Fmt.label(accountRow.modelData) + "  /  " + Fmt.shortId(accountRow.modelData.account_id)
                        checked: !!sheet.selected[accountRow.modelData.account_id]
                        onToggled: (isChecked) => { var s = Object.assign({}, sheet.selected); s[accountRow.modelData.account_id] = isChecked; sheet.selected = s }
                    }
                    Item { Layout.fillWidth: true }
                    CheckRow {
                        visible: accountRow.modelData.kind === "private" && !!sheet.selected[accountRow.modelData.account_id]
                        text: "Allow balance reads"
                        checked: !!sheet.privateRead[accountRow.modelData.account_id]
                        onToggled: (isChecked) => { var p = Object.assign({}, sheet.privateRead); p[accountRow.modelData.account_id] = isChecked; sheet.privateRead = p }
                    }
                }
            }
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.muted; font.pixelSize: 12
                    text: "The app never receives keys. Private balances stay hidden unless you allow it per account. Every transaction still needs your approval." }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                ActionButton {
                    text: "Reject"
                    compact: true
                    onClicked: sheet.store.call({ op: "reject", request_id: sheet.request.request_id, reason: "Rejected by user" }, function () { sheet.store.refresh() })
                }
                ActionButton {
                    text: "Connect"
                    tone: "primary"
                    compact: true
                    enabled: Object.keys(sheet.selected).some(function (k) { return sheet.selected[k] })
                    onClicked: {
                        var accts = Object.keys(sheet.selected).filter(function (k) { return sheet.selected[k] })
                        var priv = Object.keys(sheet.privateRead).filter(function (k) { return sheet.privateRead[k] && sheet.selected[k] })
                        sheet.store.call({ op: "approve_connect", request_id: sheet.request.request_id, accounts: accts, allow_private_balances: priv },
                                         function () { sheet.store.refresh() })
                    }
                }
            }
        }
    }
}
