pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette

Item {
    id: view
    property var store
    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        Label { text: "Recent activity"; color: Palette.ink; font.pixelSize: 17; font.bold: true; font.family: "Avenir Next" }
        Label { text: "Transactions signed by this wallet"; color: Palette.muted; font.pixelSize: 11 }
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: view.store.activity
            delegate: Rectangle {
                id: activityRow
                required property var modelData
                width: ListView.view.width
                height: 66
                radius: 12
                color: Palette.card
                border.color: Palette.border
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 11
                        color: "#1e2d36"
                        Label { anchors.centerIn: parent; text: "↗"; color: Palette.accent; font.pixelSize: 15; font.bold: true }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Label { text: activityRow.modelData.kind.replace("_", " ") + "  /  " + Fmt.toDisplay(activityRow.modelData.amount) + " LEZ"; color: Palette.ink; font.bold: true }
                        Label { text: Fmt.shortId(activityRow.modelData.from_account) + "  →  " + Fmt.shortId(activityRow.modelData.to_account) + "   /   " + activityRow.modelData.tx_hash.slice(0, 14) + "…"; color: Palette.muted; font.pixelSize: 10 }
                    }
                    Label {
                        color: activityRow.modelData.status === "included" ? Palette.green : Palette.amber
                        text: activityRow.modelData.status === "included" ? "BLOCK #" + activityRow.modelData.block_id : "SUBMITTED"
                        font.pixelSize: 9
                        font.bold: true
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: view.store.activity.length === 0
                text: "Your signed transactions will appear here."
                color: Palette.muted
            }
        }
    }
}
