import QtQuick
import "../Palette.js" as Palette

Item {
    id: control
    property alias text: editor.text
    property alias readOnly: editor.readOnly
    property alias wrapMode: editor.wrapMode
    property string placeholderText: ""
    property string fontFamily: "Avenir Next"

    implicitWidth: 360
    implicitHeight: 120

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: editor.activeFocus ? "#17232e" : "#111923"
        border.width: editor.activeFocus ? 2 : 1
        border.color: editor.activeFocus ? Palette.accent : "#344453"
    }

    Text {
        anchors.left: editor.left
        anchors.top: editor.top
        anchors.topMargin: 2
        visible: editor.text.length === 0
        text: control.placeholderText
        color: "#788798"
        font.pixelSize: 12
    }

    TextEdit {
        id: editor
        anchors.fill: parent
        anchors.margins: 12
        color: Palette.ink
        selectionColor: Palette.accent
        selectedTextColor: "#1b1510"
        font.pixelSize: 12
        font.family: control.fontFamily
        selectByMouse: true
        wrapMode: TextEdit.Wrap
    }

    function copyAll() {
        editor.selectAll()
        editor.copy()
        editor.deselect()
    }
}
