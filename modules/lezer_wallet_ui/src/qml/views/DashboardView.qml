pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

Item {
    id: view
    property var store
    property var balances: ({})
    property string syncing: ""
    signal navigate(int index)

    readonly property string activeId: store.snapshot ? store.snapshot.active_account_id : ""
    readonly property var activeAccount: store.accounts.filter(function (a) {
        return a.account_id === view.activeId
    })[0] || (store.accounts.length ? store.accounts[0] : null)
    readonly property var activeBalance: view.activeAccount ? view.balances[view.activeAccount.account_id] : null

    function refreshBalances() {
        store.accounts.forEach(function (a) {
            store.call({ op: "balance", account: a.account_id }, function (b) {
                var m = Object.assign({}, view.balances)
                m[a.account_id] = b
                view.balances = m
            }, function () {})
        })
    }

    function createAccount(kind) {
        store.call({ op: "create_account", kind: kind, label: null }, function () {
            store.refresh()
            view.refreshBalances()
        })
    }

    property string accountKey: store.accounts.map(function (a) { return a.account_id }).join(",")
    onAccountKeyChanged: refreshBalances()
    Component.onCompleted: refreshBalances()
    Connections { target: view.store; function onJobFinished() { view.refreshBalances() } }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 2
                Label { text: "OVERVIEW"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
                Label { text: "Accounts"; color: Palette.ink; font.pixelSize: 19; font.bold: true; font.family: "Avenir Next" }
            }
            Item { Layout.fillWidth: true }
            ActionButton {
                id: refreshButton
                text: "Refresh"
                compact: true
                onClicked: { view.refreshBalances(); view.store.refresh() }
            }
            ActionButton {
                id: syncButton
                text: view.syncing.length ? "Syncing private notes…" : "Sync private"
                tone: "primary"
                compact: true
                enabled: view.syncing.length === 0
                onClicked: {
                    view.syncing = "1"
                    view.store.runJob({ op: "sync" }, "sync", function () { view.syncing = ""; view.refreshBalances() })
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            radius: 16
            border.color: "#52402f"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#30231d" }
                GradientStop { position: 0.55; color: "#1b2025" }
                GradientStop { position: 1.0; color: "#151d26" }
            }
            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 20

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Label { text: "ACTIVE ACCOUNT BALANCE"; color: "#d0ab8a"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.1 }
                    RowLayout {
                        spacing: 9
                        Label {
                            text: view.activeBalance ? Fmt.toDisplay(view.activeBalance.balance)
                                  : view.activeAccount && view.activeAccount.native_balance
                                    ? Fmt.toDisplay(view.activeAccount.native_balance) : "—"
                            color: Palette.ink
                            font.pixelSize: 35
                            font.bold: true
                            font.family: "Avenir Next"
                        }
                        Label { text: "LEZ"; color: Palette.accent; font.pixelSize: 14; font.bold: true }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: view.activeAccount ? Fmt.label(view.activeAccount) + "  /  " + Fmt.shortId(view.activeAccount.account_id) : "Create an account to get started"
                        color: Palette.muted
                        font.pixelSize: 11
                        elide: Text.ElideMiddle
                    }
                }

                Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: "#514239" }

                ColumnLayout {
                    Layout.preferredWidth: 210
                    spacing: 8
                    Label { text: "QUICK ACTIONS"; color: Palette.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.1 }
                    RowLayout {
                        spacing: 8
                        ActionButton {
                            id: sendAction
                            text: "Send"
                            tone: "primary"
                            compact: true
                            onClicked: view.navigate(1)
                        }
                        ActionButton {
                            id: receiveAction
                            text: "Receive"
                            compact: true
                            onClicked: view.navigate(2)
                        }
                    }
                    Label {
                        text: view.activeBalance ? (view.activeBalance.source === "local" ? "Private balance / local state" : "Live balance / sequencer") : "Balance updates when refreshed"
                        color: "#9ca8b5"
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Label { text: "Your accounts"; color: Palette.ink; font.pixelSize: 16; font.bold: true; font.family: "Avenir Next" }
            Item { Layout.fillWidth: true }
            ActionButton {
                id: newPublic
                text: "+ Public"
                compact: true
                onClicked: view.createAccount("public")
            }
            ActionButton {
                id: newPrivate
                text: "+ Private"
                tone: "soft"
                compact: true
                onClicked: view.createAccount("private")
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: view.store.accounts
            delegate: Rectangle {
                id: accountRow
                required property var modelData
                width: ListView.view.width
                height: 76
                radius: 12
                color: view.store.snapshot && view.store.snapshot.active_account_id === modelData.account_id ? Palette.cardActive : Palette.card
                border.color: view.store.snapshot && view.store.snapshot.active_account_id === modelData.account_id ? "#72503a" : Palette.border
                readonly property var bal: view.balances[modelData.account_id]

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12
                    Rectangle {
                        Layout.preferredWidth: 35
                        Layout.preferredHeight: 35
                        radius: 11
                        color: accountRow.modelData.kind === "private" ? "#292338" : "#1e2d36"
                        Label {
                            anchors.centerIn: parent
                            text: accountRow.modelData.kind === "private" ? "P" : "A"
                            color: accountRow.modelData.kind === "private" ? "#c5a2ed" : "#8ec5bf"
                            font.bold: true
                            font.pixelSize: 13
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        RowLayout {
                            spacing: 8
                            Label { text: Fmt.label(accountRow.modelData); color: Palette.ink; font.pixelSize: 13; font.bold: true }
                            Label {
                                text: accountRow.modelData.kind === "private" ? "PRIVATE" : "PUBLIC"
                                color: accountRow.modelData.kind === "private" ? "#c5a2ed" : "#8ec5bf"
                                font.pixelSize: 9
                                font.bold: true
                            }
                            Label {
                                visible: view.store.snapshot && view.store.snapshot.active_account_id === accountRow.modelData.account_id
                                text: "ACTIVE"
                                color: Palette.accent
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: accountRow.modelData.account_id
                            color: Palette.muted
                            font.pixelSize: 10
                            font.family: "Menlo"
                            elide: Text.ElideMiddle
                        }
                    }
                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Label {
                            Layout.alignment: Qt.AlignRight
                            text: accountRow.bal ? Fmt.toDisplay(accountRow.bal.balance)
                                  : accountRow.modelData.native_balance
                                    ? Fmt.toDisplay(accountRow.modelData.native_balance) : "—"
                            color: Palette.ink
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Label {
                            Layout.alignment: Qt.AlignRight
                            text: accountRow.bal
                                  ? (accountRow.bal.source === "local" ? "PRIVATE / LOCAL" : accountRow.bal.source === "cached" ? "CACHED" : "LIVE")
                                  : accountRow.modelData.kind === "private" ? "PRIVATE / LOCAL"
                                    : accountRow.modelData.native_balance !== null ? "CACHED" : "UPDATING"
                            color: accountRow.bal && accountRow.bal.source === "live" ? Palette.green
                                   : accountRow.modelData.kind === "private" ? "#c5a2ed" : Palette.muted
                            font.pixelSize: 9
                            font.bold: true
                        }
                    }
                    ActionButton {
                        id: useButton
                        text: view.store.snapshot && view.store.snapshot.active_account_id === accountRow.modelData.account_id ? "Active" : "Use"
                        enabled: !(view.store.snapshot && view.store.snapshot.active_account_id === accountRow.modelData.account_id)
                        compact: true
                        onClicked: view.store.call({ op: "set_active", account: accountRow.modelData.account_id }, function () { view.store.refresh() })
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: view.store.accounts.length === 0
                text: "No accounts yet. Create a public or private account to begin."
                color: Palette.muted
                font.pixelSize: 13
            }
        }
    }
}
