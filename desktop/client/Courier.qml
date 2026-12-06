pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

Item {
    id: art
    required property Appearance appearance
    required property string stage
    property bool typing: false
    property bool choosingCountry: false
    property bool reduced: false
    property bool hasError: false
    property real reveal: 0
    property real shutter: 0
    property real shake: 0
    property real orbit: 0
    property real foldX: concealed ? 155 : typing ? 190 : 174
    property real foldY: concealed ? 181 : typing ? 201 : 185

    readonly property bool concealed: stage === "password"
    readonly property bool synchronizing: stage === "sync"
    readonly property bool showingCode: stage === "code" || stage === "email-code"
    readonly property bool success: stage === "ready"
    readonly property real elevation: drift.value

    function pose() {
        const height = concealed ? 16 : choosingCountry ? -18 : typing ? -10 : synchronizing ? -25 : 0
        if (reduced)
            drift.jump(height)
        else
            drift.retarget(height)
    }

    onReducedChanged: {
        pose()
        if (reduced) {
            introduction.stop()
            errorMotion.stop()
            reveal = 1
            shake = 0
        }
    }
    onTypingChanged: pose()
    onChoosingCountryChanged: pose()
    onStageChanged: {
        pose()
        if (showingCode) {
            shutter = reduced ? 1 : 0
            if (!reduced)
                codeMotion.restart()
        }
    }
    onHasErrorChanged: if (hasError && !reduced) errorMotion.restart()

    Component.onCompleted: {
        pose()
        if (reduced)
            reveal = 1
        else
            introduction.start()
    }

    SpringValue { id: drift }
    FrameAnimation {
        running: drift.active
        onTriggered: drift.advance(frameTime)
    }
    NumberAnimation on reveal {
        id: introduction
        running: false
        from: 0
        to: 1
        duration: 930
        easing.type: Easing.OutCubic
    }
    NumberAnimation on shutter {
        id: codeMotion
        running: false
        to: 1
        duration: 520
        easing.type: Easing.OutCubic
    }
    SequentialAnimation on shake {
        id: errorMotion
        running: false
        NumberAnimation { to: -13; duration: 66 }
        NumberAnimation { to: 9; duration: 90 }
        NumberAnimation { to: 0; duration: 150; easing.type: Easing.OutBack }
    }
    NumberAnimation on orbit {
        running: art.synchronizing && !art.reduced
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: 1850
    }
    Behavior on foldX {
        enabled: !art.reduced
        NumberAnimation { duration: 310; easing.type: Easing.OutCubic }
    }
    Behavior on foldY {
        enabled: !art.reduced
        NumberAnimation { duration: 310; easing.type: Easing.OutCubic }
    }

    Rectangle { anchors.fill: parent; color: art.appearance.art }

    Item {
        id: drawing
        width: 340
        height: 340
        anchors.centerIn: parent
        anchors.verticalCenterOffset: art.elevation
        anchors.horizontalCenterOffset: art.shake
        scale: Math.max(0.1, Math.min(1.32, (art.width - 34) / width, (art.height - 44) / height))

        Rectangle {
            anchors.centerIn: parent
            width: art.appearance.direction === 1 ? 300 : art.appearance.direction === 2 ? 214 : 272
            height: art.appearance.direction === 2 ? 298 : width
            radius: art.appearance.direction === 0 ? width / 2 : 0
            rotation: art.appearance.direction === 2 ? -14 : art.choosingCountry ? 22 : 0
            color: "transparent"
            border.color: art.appearance.line
            Behavior on rotation {
                enabled: !art.reduced
                NumberAnimation { duration: 380; easing.type: Easing.OutCubic }
            }
        }

        Shape {
            id: courier
            width: parent.width
            height: parent.height
            preferredRendererType: Shape.CurveRenderer
            transform: Rotation {
                origin.x: courier.width / 2
                origin.y: courier.height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: art.concealed ? -48 : 0
                Behavior on angle {
                    enabled: !art.reduced
                    NumberAnimation { duration: 420; easing.type: Easing.InOutCubic }
                }
            }

            ShapePath {
                strokeColor: "transparent"
                fillColor: art.appearance.panel
                PathSvg { path: "M48 170 L157 73 L292 141 L241 248 L150 276 L66 221 Z" }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: art.appearance.accent
                PathSvg {
                    path: "M48 170 L157 73 L" + art.foldX + " " + art.foldY + " L66 221 Z"
                }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: art.appearance.paper
                PathSvg { path: "M157 73 L292 141 L241 248 L" + art.foldX + " " + art.foldY + " Z" }
            }
            ShapePath {
                strokeWidth: 2
                strokeColor: art.appearance.ink
                fillColor: "transparent"
                trim.end: art.reveal
                PathSvg {
                    readonly property string fold: art.foldX + " " + art.foldY
                    path: "M48 170 L157 73 L292 141 L241 248 L150 276 L66 221 Z M66 221 L"
                        + fold + " L241 248 M157 73 L" + fold
                }
            }
            ShapePath {
                strokeWidth: 4
                strokeColor: art.appearance.ink
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg { path: art.concealed ? "M181 143 Q187 149 194 143 M229 154 Q235 160 242 154"
                    : "M187 138 L187 148 M235 150 L235 160" }
            }
        }

        Shape {
            x: 12
            y: 12
            width: 316
            height: 316
            visible: art.stage === "qr" || art.synchronizing || art.success
            rotation: art.synchronizing && !art.reduced ? art.orbit : 0
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 2
                strokeColor: art.appearance.accent
                fillColor: "transparent"
                PathSvg { path: art.stage === "qr"
                    ? "M0 54 V0 H54 M262 0 H316 V54 M316 262 V316 H262 M54 316 H0 V262"
                    : "M158 0 A158 158 0 0 1 316 158 M158 316 A158 158 0 0 1 0 158" }
            }
        }

        Row {
            id: codeMarks
            visible: art.showingCode
            anchors.horizontalCenter: parent.horizontalCenter
            y: 306
            spacing: 6
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    width: 14
                    height: 2 + 11 * Math.max(0, Math.min(1, (art.shutter - index * 0.1) * 2))
                    color: index % 2 === 0 ? art.appearance.accent : art.appearance.line
                }
            }
        }
    }
}
