import QtQuick
import "../Palette.js" as Palette

Item {
    id: control
    property string text: ""
    property string tone: "quiet"
    property bool compact: false
    property bool hovered: false
    property bool pressed: false
    signal clicked()

    implicitWidth: Math.max(76, label.implicitWidth + (compact ? 22 : 30))
    implicitHeight: compact ? 34 : 42
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text
    opacity: enabled ? 1 : 0.46

    Rectangle {
        anchors.fill: parent
        radius: control.compact ? 9 : 11
        color: control.tone === "primary"
               ? (control.pressed ? "#d9864c" : Palette.accent)
               : control.tone === "soft"
                 ? (control.hovered ? "#493426" : Palette.accentSoft)
                 : (control.hovered ? "#202b36" : "#141d27")
        border.width: control.tone === "primary" ? 0 : 1
        border.color: control.tone === "soft" ? "#77513a" : Palette.border
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        id: label
        anchors.centerIn: parent
        width: parent.width - 18
        text: control.text
        color: control.tone === "primary" ? "#1b1510" : Palette.ink
        font.pixelSize: control.compact ? 11 : 12
        font.bold: control.tone === "primary" || control.tone === "soft"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    MouseArea {
        anchors.fill: parent
        enabled: control.enabled
        hoverEnabled: true
        cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: control.hovered = true
        onExited: { control.hovered = false; control.pressed = false }
        onPressed: control.pressed = true
        onReleased: control.pressed = false
        onClicked: control.clicked()
    }

    Keys.onReturnPressed: if (control.enabled) control.clicked()
    Keys.onSpacePressed: if (control.enabled) control.clicked()
}
