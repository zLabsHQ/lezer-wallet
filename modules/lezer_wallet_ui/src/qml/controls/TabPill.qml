import QtQuick
import QtQuick.Layouts
import "../Palette.js" as Palette

Item {
    id: control
    property string text: ""
    property bool selected: false
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredHeight: 42
    implicitWidth: 80
    implicitHeight: 42
    Accessible.role: Accessible.PageTab
    Accessible.name: text
    Accessible.checked: selected

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 9
        color: control.selected ? Palette.accentSoft : (mouse.containsMouse ? "#1a232d" : "transparent")
        border.color: control.selected ? "#77513a" : "transparent"
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 12
        text: control.text
        color: control.selected ? Palette.accent : Palette.muted
        font.pixelSize: 11
        font.bold: control.selected
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: control.clicked()
    }
}
