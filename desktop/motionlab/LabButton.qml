import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    property url iconSource
    property bool iconOnly: false
    property bool selected: false

    implicitHeight: 40
    implicitWidth: iconOnly ? 42 : Math.max(108, label.implicitWidth + (iconSource.toString() ? 50 : 24))
    hoverEnabled: true
    opacity: enabled ? 1 : 0.55
    Accessible.name: text

    background: Rectangle {
        color: control.selected ? "#313a27" : control.down ? "#32382d" : control.hovered ? "#272c24" : "#1d211c"
        border.color: control.visualFocus ? "#d9fb9a" : control.selected ? "#647052" : "#363d31"
        radius: 5
    }

    contentItem: Item {
        Image {
            id: buttonIcon
            source: control.iconSource
            visible: control.iconSource.toString() !== ""
            width: 18
            height: 18
            sourceSize: Qt.size(32, 32)
            x: control.iconOnly ? (parent.width - width) / 2 : 11
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            visible: !control.iconOnly
            text: control.text
            color: control.selected ? "#d9fb9a" : "#e4e6dc"
            font.pixelSize: 13
            font.weight: Font.Medium
            x: buttonIcon.visible ? 39 : (parent.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
