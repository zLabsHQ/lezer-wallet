pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "views"
import "modals"
import "controls"
import "Palette.js" as Palette

Rectangle {
    id: root
    implicitWidth: 980
    implicitHeight: 700
    color: Palette.canvas

    property alias store: walletStore
    property int activeTab: 0
    WalletStore { id: walletStore }

    // Approval requests from dApps arrive as provider events; snapshot polling is the fallback.
    Component.onCompleted: {
        if (typeof logos !== "undefined" && logos) {
            logos.onModuleEvent(walletStore.providerModule, "approvalRequested")
            logos.onModuleEvent(walletStore.providerModule, "requestResolved")
        }
    }
    Connections {
        target: typeof logos !== "undefined" ? logos : null
        ignoreUnknownSignals: true
        function onModuleEventReceived(moduleName, eventName, data) {
            if (moduleName === walletStore.providerModule) walletStore.refresh()
        }
    }

    readonly property var pendingTop: walletStore.pendingRequests.length ? walletStore.pendingRequests[0] : null
    readonly property bool unlocked: walletStore.lockState === "unlocked" || walletStore.lockState === "deferred_lock_pending"

    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        width: 430
        height: 250
        opacity: 0.32
        radius: 150
        color: Palette.accentSoft
        z: 0
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 16
        z: 1

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 13
                color: Palette.accentSoft
                border.color: "#77513a"
                Label {
                    anchors.centerIn: parent
                    text: "L"
                    color: Palette.accent
                    font.pixelSize: 23
                    font.bold: true
                    font.family: "Avenir Next"
                }
            }

            ColumnLayout {
                spacing: 1
                Label { text: "LEZER  /  SELF-CUSTODY"; color: Palette.accent; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.4 }
                Label { text: "Your wallet"; color: Palette.ink; font.pixelSize: 23; font.bold: true; font.family: "Avenir Next" }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredHeight: 38
                Layout.preferredWidth: networkLabel.implicitWidth + 28
                radius: 19
                color: "#111923"
                border.color: Palette.border
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 13
                    anchors.rightMargin: 13
                    spacing: 8
                    Rectangle { Layout.preferredWidth: 7; Layout.preferredHeight: 7; radius: 4; color: walletStore.providerReachable ? Palette.green : Palette.amber }
                    Label {
                        id: networkLabel
                        color: Palette.muted
                        font.pixelSize: 12
                        text: walletStore.snapshot
                              ? walletStore.snapshot.network_id
                                + (walletStore.snapshot.last_seen_block ? "  /  #" + walletStore.snapshot.last_seen_block : "")
                              : "Connecting to wallet"
                    }
                }
            }

            ActionButton {
                visible: root.unlocked
                text: "Lock"
                tone: "quiet"
                onClicked: walletStore.call({ op: "lock" }, function () { walletStore.refresh() })
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: walletStore.lastError.length > 0
            radius: 12
            color: "#2a1719"
            border.color: "#69383b"
            implicitHeight: errLabel.implicitHeight + 24
            Label {
                id: errLabel
                anchors.fill: parent
                anchors.margins: 12
                text: walletStore.lastError
                color: Palette.red
                wrapMode: Text.Wrap
                font.pixelSize: 12
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: !!walletStore.inFlight
            color: "#18262d"
            radius: 12
            border.color: "#2b4a4b"
            implicitHeight: 48
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                BusyIndicator { running: parent.visible; implicitWidth: 22; implicitHeight: 22 }
                Label {
                    color: Palette.green
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.pixelSize: 12
                    text: walletStore.inFlight
                          ? walletStore.inFlight.description + (walletStore.inFlight.requires_zk_proof ? "  /  building a zero-knowledge proof on this device; this may take several minutes" : "  /  submitting")
                          : ""
                }
            }
        }

        OnboardingView {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: !root.unlocked
            store: walletStore
        }

        Rectangle {
            visible: root.unlocked
            Layout.fillWidth: true
            Layout.preferredHeight: 50
            radius: 13
            color: "#10161e"
            border.color: Palette.border
            RowLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 2
                Repeater {
                    model: [
                        { label: "Accounts", index: 0 },
                        { label: "Send", index: 1 },
                        { label: "Receive", index: 2 },
                        { label: "Activity", index: 3 },
                        { label: "Tokens", index: 4 },
                        { label: "Apps" + (walletStore.pendingRequests.length ? "  " + walletStore.pendingRequests.length : ""), index: 5 }
                    ]
                    delegate: TabPill {
                        required property var modelData
                        text: modelData.label
                        selected: root.activeTab === modelData.index
                        onClicked: root.activeTab = modelData.index
                    }
                }
            }
        }

        Rectangle {
            visible: root.unlocked
            Layout.fillWidth: true; Layout.fillHeight: true
            radius: 18
            color: "#0e141b"
            border.color: Palette.border
            clip: true
            StackLayout {
                anchors.fill: parent
                anchors.margins: 18
                currentIndex: root.activeTab
                DashboardView { store: walletStore; onNavigate: (index) => root.activeTab = index }
                SendView { store: walletStore }
                ReceiveView { store: walletStore }
                ActivityView { store: walletStore }
                TokenView { store: walletStore }
                SessionsView { store: walletStore }
            }
        }
    }

    // Pending dApp requests are shown modally, one at a time, until resolved.
    // Each sheet only ever receives requests of its own kind.
    readonly property var pendingConnect: pendingTop !== null && pendingTop.kind === "connect" ? pendingTop : null
    readonly property var pendingProposal: pendingTop !== null && pendingTop.kind === "proposal" ? pendingTop : null
    ConnectSheet {
        anchors.fill: parent
        visible: root.unlocked && root.pendingConnect !== null
        request: root.pendingConnect
        store: walletStore
    }
    ApprovalSheet {
        anchors.fill: parent
        visible: root.unlocked && root.pendingProposal !== null
        request: root.pendingProposal
        store: walletStore
    }
}
