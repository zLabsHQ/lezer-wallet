pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../Palette.js" as Palette

Item {
    id: picker
    property var model: []
    property int currentIndex: -1
    property bool expanded: false
    readonly property string currentText: currentIndex >= 0 && currentIndex < model.length ? model[currentIndex] : ""
    signal activated(string value)

    Layout.fillWidth: true
    Layout.preferredHeight: 44
    implicitHeight: 44
    implicitWidth: 260
    z: expanded ? 20 : 0
    activeFocusOnTab: true
    Accessible.role: Accessible.ComboBox
    Accessible.name: currentText.length ? currentText : "Choose an account"

    onModelChanged: {
        if (model && model.length && currentIndex < 0) currentIndex = 0
        if (!model || currentIndex >= model.length) currentIndex = -1
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: picker.expanded ? "#17232e" : "#111923"
        border.color: picker.expanded ? Palette.accent : "#344453"
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 13
        anchors.right: arrow.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: picker.currentText.length ? picker.currentText : "Choose an account"
        color: picker.currentText.length ? Palette.ink : Palette.muted
        font.pixelSize: 12
        elide: Text.ElideMiddle
    }

    Text {
        id: arrow
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: picker.expanded ? "^" : "v"
        color: Palette.accent
        font.pixelSize: 13
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { picker.expanded = !picker.expanded; picker.forceActiveFocus() }
    }

    Rectangle {
        visible: picker.expanded && picker.model.length > 0
        x: 0
        y: picker.height + 6
        width: picker.width
        height: Math.min(picker.model.length * 42 + 8, 218)
        radius: 10
        color: "#111923"
        border.color: Palette.border
        clip: true
        ListView {
            id: accountList
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            model: picker.model
            delegate: Rectangle {
                id: option
                required property string modelData
                required property int index
                width: accountList.width
                height: 42
                radius: 7
                color: mouse.containsMouse || picker.currentIndex === option.index ? "#202d39" : "transparent"
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    text: option.modelData
                    color: Palette.ink
                    font.pixelSize: 11
                    elide: Text.ElideMiddle
                    verticalAlignment: Text.AlignVCenter
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        picker.currentIndex = option.index
                        picker.expanded = false
                        picker.activated(picker.currentText)
                    }
                }
            }
        }
    }

    Keys.onReturnPressed: picker.expanded = !picker.expanded
    Keys.onSpacePressed: picker.expanded = !picker.expanded
    Keys.onEscapePressed: picker.expanded = false
    Keys.onDownPressed: if (picker.expanded && picker.currentIndex + 1 < picker.model.length) picker.currentIndex += 1
    Keys.onUpPressed: if (picker.expanded && picker.currentIndex > 0) picker.currentIndex -= 1
}
