pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0
    property real targetPixel: 0
    property bool initialized: false

    function aim(pixel: real) {
        targetPixel = Math.max(26, Math.min(width - 26, pixel))
        if (profile === 2)
            motion.jump(targetPixel)
        else
            motion.retarget(targetPixel)
    }

    onProfileChanged: if (profile === 2) motion.jump(targetPixel)
    function initialize() {
        if (initialized || width < 52)
            return
        motion.jump(width * 0.26)
        targetPixel = motion.value
        initialized = true
    }

    onWidthChanged: {
        if (initialized)
            aim(targetPixel)
        else
            initialize()
    }
    Component.onCompleted: initialize()

    SpringValue { id: motion }
    FrameAnimation {
        running: motion.active
        onTriggered: motion.advance(frameTime)
    }

    TapHandler { onTapped: point => demo.aim(point.position.x) }

    Rectangle {
        x: 26
        y: parent.height / 2
        width: parent.width - x * 2
        height: 1
        color: "#627554"
    }

    Repeater {
        model: 17
        Rectangle {
            required property int index
            x: 26 + index * (demo.width - 52) / 16
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: index % 4 === 0 ? 20 : 8
            color: "#627554"
        }
    }

    Rectangle {
        x: demo.targetPixel
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 112
        color: "#b9d985"
    }

    Rectangle {
        x: motion.value - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 58
        height: 58
        radius: 29
        color: "#d9fb9a"

        Image {
            anchors.centerIn: parent
            width: 22
            height: 22
            source: "icons/crosshair.svg"
            sourceSize: Qt.size(32, 32)
            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                color: "#354727"
                radius: 15
                z: -1
            }
        }
    }

    LabButton {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        text: "Сменить цель"
        iconSource: "icons/rotate-ccw.svg"
        onClicked: demo.aim(demo.targetPixel > demo.width / 2 ? demo.width * 0.24 : demo.width * 0.76)
    }
}
