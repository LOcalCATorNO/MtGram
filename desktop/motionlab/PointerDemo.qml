import QtQuick

Item {
    id: demo
    property int profile: 0
    property bool latched: false
    readonly property real horizontal: profile !== 2 && hover.hovered ? 2 * hover.point.position.x / width - 1 : 0
    readonly property real vertical: profile !== 2 && hover.hovered ? 2 * hover.point.position.y / height - 1 : 0

    Rectangle {
        id: surface
        width: Math.min(demo.width * 0.71, 510)
        height: demo.height * 0.63
        anchors.centerIn: parent
        color: demo.latched ? "#384d2a" : "#233020"
        border.color: "#8baa72"
        border.width: 2
        transform: [
            Rotation {
                origin.x: surface.width / 2
                origin.y: surface.height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: demo.profile === 2 ? 0 : demo.horizontal * 23
            },
            Rotation {
                origin.x: surface.width / 2
                origin.y: surface.height / 2
                axis { x: 1; y: 0; z: 0 }
                angle: demo.profile === 2 ? 0 : -demo.vertical * 21
            }
        ]

        Rectangle {
            x: (parent.width - width) * (0.5 + 0.42 * demo.horizontal)
            y: (parent.height - height) * (0.5 + 0.42 * demo.vertical)
            width: 42
            height: 42
            color: "transparent"
            radius: 21
            border.color: "#c5e795"
        }
    }

    HoverHandler { id: hover; cursorShape: demo.profile === 2 ? Qt.ArrowCursor : Qt.BlankCursor }
    TapHandler { onTapped: demo.latched = !demo.latched }

    Image {
        visible: hover.hovered && demo.profile !== 2
        x: hover.point.position.x - 4
        y: hover.point.position.y - 3
        width: 24
        height: 24
        source: "icons/mouse-pointer-2.svg"
        sourceSize: Qt.size(48, 48)
    }

    LabButton {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        text: demo.latched ? "Отпустить" : "Зафиксировать"
        iconSource: "icons/crosshair.svg"
        selected: demo.latched
        onClicked: demo.latched = !demo.latched
        z: 2
    }
}
