import QtQuick
import QtQuick.Shapes

Item {
    id: demo
    property int profile: 0
    property bool crossed: false
    property real progress: 0
    property real reveal: 1

    function morph() {
        crossed = !crossed
        if (profile === 2) {
            progress = crossed ? 1 : 0
            return
        }
        shapeMotion.to = crossed ? 1 : 0
        shapeMotion.restart()
    }

    function draw() {
        if (profile === 2)
            return
        trace.stop()
        reveal = 0
        trace.start()
    }

    onProfileChanged: {
        if (profile === 2) {
            shapeMotion.stop()
            trace.stop()
            progress = crossed ? 1 : 0
            reveal = 1
        }
    }

    NumberAnimation on progress {
        id: shapeMotion
        running: false
        duration: 480
        easing.type: Easing.InOutCubic
    }

    NumberAnimation on reveal {
        id: trace
        running: false
        to: 1
        duration: 710
        easing.type: Easing.OutCubic
    }

    Rectangle {
        width: Math.min(demo.width, demo.height) * 0.65
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -22
        color: "#191f17"
        border.color: "#414e37"

        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: 1
            color: "#293225"
        }

        Shape {
            anchors.centerIn: parent
            width: 24
            height: 24
            scale: parent.width / 35
            preferredRendererType: Shape.CurveRenderer

            // The morph joins Lucide's menu and x paths in their original 24-unit viewBox.
            MorphPath { row: 0; progress: demo.progress; reveal: demo.reveal }
            MorphPath { row: 1; progress: demo.progress; reveal: demo.reveal }
            MorphPath { row: 2; progress: demo.progress; reveal: demo.reveal }
        }
    }

    component MorphPath: ShapePath {
        id: stroke
        required property int row
        required property real progress
        required property real reveal
        readonly property real y0: 6 + row * 6
        strokeColor: "#d9fb9a"
        fillColor: "transparent"
        strokeWidth: row === 1 ? 1.65 * (1 - progress) : 1.65
        capStyle: ShapePath.RoundCap
        trim.end: reveal
        PathSvg {
            readonly property real t: stroke.progress
            path: stroke.row === 1
                ? "M " + (4 + 8 * t) + " 12 H " + (20 - 8 * t)
                : "M " + (4 + 2 * t) + " " + stroke.y0 + " L "
                  + (20 - 2 * t) + " " + (stroke.y0 + (stroke.row === 0 ? 12 : -12) * t)
        }
    }

    Row {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        spacing: 8
        LabButton {
            text: "Морфинг"
            iconSource: "icons/menu.svg"
            onClicked: demo.morph()
        }
        LabButton {
            text: "Контур"
            iconSource: "icons/scan-line.svg"
            enabled: demo.profile !== 2
            onClicked: demo.draw()
        }
    }
}
