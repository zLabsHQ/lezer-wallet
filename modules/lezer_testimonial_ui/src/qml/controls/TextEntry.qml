import QtQuick
import "../Palette.js" as Palette

Item {
    id: control
    property alias text: input.text
    property alias echoMode: input.echoMode
    property alias inputMethodHints: input.inputMethodHints
    property alias maximumLength: input.maximumLength
    property alias readOnly: input.readOnly
    property string placeholderText: ""
    signal accepted()

    implicitWidth: 280
    implicitHeight: 44
    activeFocusOnTab: true
    Accessible.role: Accessible.EditableText

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: input.activeFocus ? "#17232e" : "#111923"
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? Palette.accent : "#344453"
    }

    Text {
        anchors.left: input.left
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: control.placeholderText
        color: "#788798"
        font.pixelSize: 12
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 13
        color: Palette.ink
        selectionColor: Palette.accent
        selectedTextColor: "#1b1510"
        verticalAlignment: TextInput.AlignVCenter
        font.pixelSize: 12
        font.family: "Avenir Next"
        selectByMouse: true
        onAccepted: control.accepted()
    }
}
