pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0
    readonly property bool gpu: profile !== 2 && GraphicsInfo.api !== GraphicsInfo.Software
    readonly property ShaderEffect effect: shader.item as ShaderEffect
    readonly property bool shaderReady: effect !== null && effect.status === ShaderEffect.Compiled
    readonly property string shaderError: effect !== null && effect.status === ShaderEffect.Error
                                         ? effect.log : ""
    readonly property real lightX: hover.hovered ? hover.point.position.x : width * 0.68
    readonly property real lightY: hover.hovered ? hover.point.position.y : height * 0.27

    Rectangle {
        id: chart
        anchors.fill: parent
        color: "#131811"

        Repeater {
            model: Math.max(0, Math.ceil(chart.width / 32))
            Rectangle {
                required property int index
                x: index * 32
                width: index % 4 === 0 ? 2 : 1
                height: chart.height
                color: index % 4 === 0 ? "#51634a" : "#2b3728"
            }
        }

        Repeater {
            model: Math.max(0, Math.ceil(chart.height / 32))
            Rectangle {
                required property int index
                y: index * 32
                width: chart.width
                height: 1
                color: index % 4 === 0 ? "#617454" : "#333d2e"
            }
        }

        Text {
            x: 28
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 42
            text: "REFRACTION"
            color: "#72835d"
            font.family: "Segoe UI"
            font.pixelSize: Math.min(chart.width / 7.5, 116)
            font.weight: Font.Black
            font.letterSpacing: -3
        }

        Rectangle {
            x: parent.width * 0.56
            y: parent.height * 0.17
            width: 9
            height: parent.height * 0.66
            color: "#caee89"
            rotation: 28
        }
    }

    ShaderEffectSource {
        id: chartTexture
        sourceItem: demo.gpu ? chart : null
        textureSize: Qt.size(Math.max(1, Math.round(chart.width * (demo.profile === 1 ? 0.65 : 1))),
                             Math.max(1, Math.round(chart.height * (demo.profile === 1 ? 0.65 : 1))))
        visible: false
    }

    Item {
        id: lens
        width: Math.min(290, demo.width * 0.48)
        height: Math.min(174, demo.height * 0.58)
        x: Math.max(0, Math.min(demo.width - width, (hover.hovered ? demo.lightX : demo.width * 0.48) - width / 2))
        y: Math.max(0, Math.min(demo.height - height, (hover.hovered ? demo.lightY : demo.height * 0.49) - height / 2))

        Loader {
            id: shader
            anchors.fill: parent
            active: demo.gpu
            sourceComponent: ShaderEffect {
                property var source: chartTexture
                property point lensSize: Qt.point(width, height)
                property point sceneSize: Qt.point(chart.width, chart.height)
                property point lensOrigin: Qt.point(lens.x, lens.y)
                property point light: Qt.point(demo.lightX + 55, demo.lightY - 55)
                property real dispersion: demo.profile === 0 ? 4.0 : 0.0
                fragmentShader: "qrc:/motion/shaders/glass.frag.qsb"
            }
        }

        Rectangle {
            visible: !demo.gpu
            anchors.fill: parent
            radius: 26
            color: "#df263222"
            border.color: "#9bae88"
        }

        Text {
            anchors.centerIn: parent
            text: demo.gpu ? "LIQUID GLASS" : "БЕЗ ШЕЙДЕРА"
            color: "#f1f7e9"
            font.family: "Consolas"
            font.pixelSize: 14
            font.letterSpacing: 2
        }
    }

    HoverHandler { id: hover }
}
