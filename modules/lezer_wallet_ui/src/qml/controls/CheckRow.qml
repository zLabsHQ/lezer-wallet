import QtQuick
import "../Palette.js" as Palette

Item {
    id: control
    property string text: ""
    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: label.implicitWidth + 34
    implicitHeight: Math.max(24, label.implicitHeight)
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked

    Rectangle {
        id: box
        width: 18
        height: 18
        radius: 5
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        color: control.checked ? Palette.accent : "#111923"
        border.color: control.checked ? Palette.accent : "#536273"
        Text {
            anchors.centerIn: parent
            text: "✓"
            visible: control.checked
            color: "#1b1510"
            font.pixelSize: 12
            font.bold: true
        }
    }

    Text {
        id: label
        anchors.left: box.right
        anchors.leftMargin: 9
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: control.text
        color: Palette.ink
        font.pixelSize: 11
        wrapMode: Text.Wrap
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            control.checked = !control.checked
            control.toggled(control.checked)
        }
    }

    Keys.onSpacePressed: {
        control.checked = !control.checked
        control.toggled(control.checked)
    }
}
