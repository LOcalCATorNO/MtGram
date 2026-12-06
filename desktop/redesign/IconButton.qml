import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control
    required property Theme tones
    required property string glyphName
    property color ink: tones.muted
    property bool selected: false
    property bool reduced: false
    property real morph: 0
    property bool danger: false
    implicitWidth: 34
    implicitHeight: 34
    hoverEnabled: true

    background: Rectangle {
        color: control.selected ? control.tones.selection
            : control.hovered || control.down ? (control.danger ? control.tones.brand : control.tones.selection)
            : "transparent"
        radius: control.width >= 40 ? 10 : 8
        border.width: control.visualFocus ? 1 : 0
        border.color: control.tones.brand
    }
    contentItem: Glyph {
        name: control.glyphName
        ink: control.danger && (control.hovered || control.down) ? control.tones.inverse : control.ink
        progress: control.morph
        weight: control.down ? 2.05 : control.hovered ? 1.85 : 1.65
        width: 19
        height: 19
    }
    leftPadding: (width - 19) / 2
    rightPadding: leftPadding
    topPadding: (height - 19) / 2
    bottomPadding: topPadding
}
