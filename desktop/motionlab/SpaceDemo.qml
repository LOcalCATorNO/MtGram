pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0
    property int destination: 0

    function choose(index: int) {
        destination = index
        if (profile === 2)
            orbit.jump(index)
        else
            orbit.retarget(index)
    }

    onProfileChanged: if (profile === 2) orbit.jump(destination)

    SpringValue { id: orbit }
    FrameAnimation {
        running: orbit.active
        onTriggered: orbit.advance(frameTime)
    }

    Item {
        id: viewport
        clip: true
        x: 25
        y: 22
        width: parent.width - 50
        height: parent.height - 89

        Repeater {
            model: [
                {name: "ОПТИКА", icon: "aperture", fill: "#263423", line: "#84986f"},
                {name: "ВЕКТОР", icon: "scan-line", fill: "#343426", line: "#b1a877"},
                {name: "ДВИЖЕНИЕ", icon: "move", fill: "#263334", line: "#83a4a4"}
            ]

            Rectangle {
                id: plane
                required property int index
                required property var modelData
                readonly property real offset: index - orbit.value
                x: viewport.width * (0.09 + 0.50 * offset)
                y: (viewport.height - height) / 2
                width: viewport.width * 0.82
                height: viewport.height * (1 - 0.12 * Math.min(1, Math.abs(offset)))
                visible: Math.abs(offset) < 1.65
                z: 3 - Math.abs(offset)
                color: modelData.fill
                border.color: modelData.line
                transform: Rotation {
                    origin.x: plane.width / 2
                    origin.y: plane.height / 2
                    axis { x: 0; y: 1; z: 0 }
                    angle: Math.max(-65, Math.min(65, -44 * plane.offset))
                }

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -11
                    width: Math.min(90, plane.height * 0.36)
                    height: width
                    source: "icons/" + plane.modelData.icon + ".svg"
                    sourceSize: Qt.size(192, 192)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 16
                    text: plane.modelData.name
                    color: "#e5e9db"
                    font.family: "Consolas"
                    font.pixelSize: 13
                    font.letterSpacing: 2
                }
            }
        }
    }

    Row {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        spacing: 7

        Repeater {
            model: ["Оптика", "Вектор", "Движение"]
            LabButton {
                required property int index
                required property string modelData
                text: modelData
                selected: demo.destination === index
                onClicked: demo.choose(index)
            }
        }
    }
}
