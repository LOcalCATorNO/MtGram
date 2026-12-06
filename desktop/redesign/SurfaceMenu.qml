pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: menu
    required property Theme tones
    required property Item backdrop
    required property var entries
    property bool open: false
    property bool reduced: false
    signal chosen(string key)
    readonly property real t: Math.max(0, Math.min(1, reveal.value))
    readonly property bool effect: !reduced && GraphicsInfo.api !== GraphicsInfo.Software
    width: 205
    height: (entries.length * 38 + 12) * t
    visible: t > 0.001
    clip: true

    SpringDriver { id: reveal; target: menu.open ? 1 : 0; reduced: menu.reduced }

    Rectangle {
        anchors.fill: parent
        radius: 8 + 4 * menu.t
        color: menu.tones.overlay
        border.color: menu.tones.stroke
    }

    ShaderEffectSource {
        id: capture
        sourceItem: menu.effect && menu.visible ? menu.backdrop : null
        sourceRect: Qt.rect(menu.x, menu.y, menu.width, Math.max(1, menu.height))
        textureSize: Qt.size(Math.max(1, Math.round(menu.width * 0.65)),
                             Math.max(1, Math.round(menu.height * 0.65)))
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        visible: menu.effect && menu.visible
        property var source: capture
        property point layerSize: Qt.point(width, height)
        property color tint: menu.tones.paper
        fragmentShader: "qrc:/review/shaders/control.frag.qsb"
    }

    Column {
        x: 6; y: 6
        width: parent.width - 12
        Repeater {
            model: menu.entries
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                objectName: "popup-" + modelData.key
                width: parent.width
                height: 38
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label
                Accessible.onPressAction: menu.chosen(modelData.key)
                Keys.onReturnPressed: menu.chosen(modelData.key)

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: pointer.hovered || row.activeFocus ? menu.tones.selection : "transparent"
                }
                Glyph {
                    x: 8 + 10 * (1 - menu.t)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18
                    name: row.modelData.glyphName; ink: menu.tones.brand
                    weight: pointer.hovered ? 2 : 1.65
                }
                Text {
                    x: 36 + (row.index + 1) * 8 * (1 - menu.t)
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    color: menu.tones.ink
                    font.family: menu.tones.family
                    font.pixelSize: 13
                }
                HoverHandler { id: pointer; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: menu.chosen(row.modelData.key) }
            }
        }
    }
}
