pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Format.js" as Fmt
import "../Palette.js" as Palette
import "../controls"

// Renders ONLY the TransactionSummary built in Rust and returns a decision bound to its
// digest. The UI cannot change what is signed. Unverified/critical gates require explicit
// acknowledgement; a failed balance precheck blocks approval.
Rectangle {
    id: sheet
    property var request
    property var store
    property string error: ""
    property bool submitting: false
    readonly property string activeRequestId: request ? request.request_id : ""
    color: "#cc000000"

    readonly property var s: request ? request.summary_json : null
    readonly property bool blocked: !!(s && s.precheck && (s.precheck.result === "insufficient_funds" || s.precheck.result === "blocked"))
    readonly property var badgeColors: ({
        protocol_builtin: Palette.green, verified_source: Palette.green, known_but_unverified: "#8ec5bf",
        no_registry_entry: Palette.amber, mismatch_or_error: Palette.red
    })

    onActiveRequestIdChanged: { error = ""; submitting = false; ackBox.checked = false; overrideBox.checked = false }
    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 620); radius: 16; color: Palette.panel; border.color: Palette.border
        implicitHeight: col.implicitHeight + 32
        height: implicitHeight
        ColumnLayout {
            id: col
            anchors.fill: parent; anchors.margins: 16; spacing: 10
            visible: !!sheet.s

            Label { text: "Review transaction"; color: Palette.ink; font.pixelSize: 19; font.bold: true; font.family: "Avenir Next" }
            Label { text: "Requested by module  /  " + (sheet.s ? sheet.s.originating_dapp : ""); color: Palette.muted; font.pixelSize: 11 }
            Label { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.ink; font.pixelSize: 16; font.bold: true; text: sheet.s ? sheet.s.headline : "" }

            GridLayout {
                columns: 2; columnSpacing: 12; rowSpacing: 4
                Label { text: "Amount"; color: Palette.muted }      Label { text: sheet.s ? Fmt.toDisplay(sheet.s.amount) : ""; color: Palette.ink }
                Label { text: "From"; color: Palette.muted }        Label { text: sheet.s ? sheet.s.from : ""; color: Palette.ink; elide: Text.ElideMiddle; Layout.maximumWidth: 440 }
                Label { text: "To"; color: Palette.muted }          Label { text: sheet.s ? sheet.s.to : ""; color: Palette.ink; elide: Text.ElideMiddle; Layout.maximumWidth: 440 }
                Label { text: "Privacy"; color: Palette.muted }     Label { text: sheet.s ? sheet.s.privacy_mode : ""; color: Palette.ink }
                Label { text: "Max fee"; color: Palette.muted; visible: !!(sheet.s && sheet.s.max_fee) }
                Label { text: sheet.s && sheet.s.max_fee ? Fmt.toDisplay(sheet.s.max_fee) : ""; color: Palette.ink; visible: !!(sheet.s && sheet.s.max_fee) }
                Label { text: "Program"; color: Palette.muted }
                Label {
                    text: sheet.s ? sheet.s.verification_badge.label : ""
                    color: sheet.s ? (sheet.badgeColors[sheet.s.verification_badge.state] || Palette.amber) : Palette.amber
                }
            }

            Repeater {
                model: sheet.s ? sheet.s.warnings : []
                Label {
                    id: warningRow
                    required property var modelData
                    Layout.fillWidth: true; wrapMode: Text.Wrap
                    color: warningRow.modelData.severity === "critical_red_override" ? Palette.red : warningRow.modelData.severity === "amber_gate" ? Palette.amber : Palette.muted
                    text: "• " + warningRow.modelData.title + ": " + warningRow.modelData.message
                }
            }

            Label {
                visible: sheet.blocked
                Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.red
                text: !sheet.blocked ? ""
                      : sheet.s.precheck.result === "blocked" ? sheet.s.precheck.reason
                      : "Insufficient balance: available " + Fmt.toDisplay(sheet.s.precheck.available) + ", required " + Fmt.toDisplay(sheet.s.precheck.required)
            }
            CheckRow { id: ackBox; visible: !!(sheet.s && sheet.s.requires_unverified_ack); text: "I understand this program's source is not verified" }
            CheckRow { id: overrideBox; visible: !!(sheet.s && sheet.s.requires_critical_override); text: "I understand this is a critical, irreversible operation" }
            Label { visible: sheet.error.length > 0; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Palette.red; text: sheet.error }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                ActionButton {
                    text: "Reject"
                    compact: true
                    enabled: !sheet.submitting
                    onClicked: sheet.store.call({ op: "reject", request_id: sheet.request.request_id, reason: "Rejected by user" }, function () { sheet.store.refresh() })
                }
                ActionButton {
                    text: sheet.submitting ? "Executing…" : "Approve"
                    tone: "primary"
                    compact: true
                    enabled: !!sheet.s && !sheet.submitting && !sheet.blocked
                             && (!sheet.s.requires_unverified_ack || ackBox.checked)
                             && (!sheet.s.requires_critical_override || overrideBox.checked)
                    onClicked: {
                        sheet.submitting = true
                        sheet.store.runJob({ op: "approve_proposal", decision: {
                                proposal_id: sheet.request.request_id,
                                summary_digest_hex: sheet.s.summary_digest_hex,
                                acknowledged_unverified: ackBox.checked,
                                critical_override: overrideBox.checked } },
                            "approve", function (st) {
                                sheet.submitting = false
                                if (st.state === "failed") sheet.error = Fmt.errorText(st.error)
                                sheet.store.refresh()
                            })
                    }
                }
            }
        }
    }
}
