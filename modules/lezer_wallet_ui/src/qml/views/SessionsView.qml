pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

// Connected Basecamp modules. The origin shown is the host-authenticated module name.
Item {
    id: view
    property var store
    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        Label { text: "Connected apps"; color: Palette.ink; font.pixelSize: 17; font.bold: true; font.family: "Avenir Next" }
        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 6
            model: view.store.sessions
            delegate: Rectangle {
                id: sessionRow
                required property var modelData
                width: ListView.view.width; height: 66; radius: 12; color: Palette.card; border.color: Palette.border
                RowLayout {
                    anchors.fill: parent; anchors.margins: 10
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Label { text: sessionRow.modelData.dapp_name + "  /  " + sessionRow.modelData.dapp_origin; color: Palette.ink; font.bold: true }
                        Label { text: sessionRow.modelData.authorized_accounts.map(Fmt.shortId).join(", ") + "  /  expires " + new Date(sessionRow.modelData.expires_at * 1000).toLocaleString(); color: Palette.muted; font.pixelSize: 10 }
                    }
                    ActionButton {
                        text: "Disconnect"
                        tone: "quiet"
                        compact: true
                        onClicked: view.store.call({ op: "revoke_session", session_id: sessionRow.modelData.session_id }, function () { view.store.refresh() })
                    }
                }
            }
            Label { anchors.centerIn: parent; visible: view.store.sessions.length === 0; text: "No connected apps yet"; color: Palette.muted }
        }
    }
}
