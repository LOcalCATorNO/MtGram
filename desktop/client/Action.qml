import QtQuick
import QtQuick.Templates as Template

Template.Button {
    id: button
    required property Appearance appearance
    property bool primary: false
    property bool reduced: false

    implicitHeight: 40
    implicitWidth: caption.implicitWidth + 26
    hoverEnabled: true

    background: Rectangle {
        color: button.primary ? button.appearance.accent
            : button.hovered ? button.appearance.art : button.appearance.panel
        border.color: button.activeFocus ? button.appearance.accent : button.appearance.line
        border.width: button.activeFocus ? 2 : 1

        Rectangle {
            anchors.bottom: parent.bottom
            width: button.down ? parent.width : button.hovered ? parent.width * 0.45 : 0
            height: 2
            color: button.primary ? button.appearance.accentInk : button.appearance.accent
            Behavior on width {
                enabled: !button.reduced
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }
        }
    }

    contentItem: Text {
        id: caption
        text: button.text
        font.family: button.appearance.family
        font.pixelSize: 13
        color: button.primary ? button.appearance.accentInk : button.appearance.ink
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    opacity: enabled ? 1 : 0.55
}
