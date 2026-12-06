pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: panel
    required property Theme tones
    required property var chat
    property bool open: false
    property bool settings: false
    property bool reduced: false
    property int settingsPage: 0
    signal closeRequested
    signal sectionSelected(int page)
    signal reducedRequested(bool value)
    signal mediaRequested(rect bounds)

    clip: true
    Rectangle { anchors.fill: parent; color: panel.tones.paper }
    Rectangle { width: 1; height: parent.height; color: panel.tones.stroke }

    SpringDriver { id: banner; target: panel.open ? 110 : 66; reduced: panel.reduced }
    SpringDriver { id: fold; target: panel.settingsPage === 0 ? 0 : 1; reduced: panel.reduced }

    Item {
        anchors.fill: parent
        visible: !panel.settings

        Item {
            x: 1
            width: parent.width - x
            height: banner.value
            clip: true
            Image {
                width: parent.width
                height: 120
                source: "assets/ridge.svg"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(450, 280)
            }
        }

        IconButton {
            objectName: "closeProfile"
            x: Math.max(12, parent.width - 44); y: 9
            tones: panel.tones; glyphName: "close"; text: "Закрыть профиль"; selected: true
            visible: panel.open
            onClicked: panel.closeRequested()
        }

        Column {
            x: 24
            y: panel.open ? 155 : 87
            width: Math.max(1, parent.width - 48)
            spacing: 12
            Behavior on y {
                enabled: !panel.reduced
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }
            Text {
                width: parent.width
                text: panel.chat.name
                color: panel.tones.ink
                font.family: panel.tones.family
                font.pixelSize: 21
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: panel.chat.note
                color: panel.tones.muted
                font.family: panel.tones.family
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Rectangle { width: parent.width; height: 1; color: panel.tones.stroke }
            Text {
                text: "Общие медиа"
                color: panel.tones.ink
                font.family: panel.tones.family
                font.weight: Font.DemiBold
                font.pixelSize: 14
                visible: panel.chat.key === "mira"
            }
            Image {
                id: preview
                objectName: "profileMedia"
                width: parent.width
                height: width * 560 / 900
                visible: panel.chat.key === "mira"
                source: "assets/ridge.svg"
                sourceSize: Qt.size(420, 260)
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: panel.mediaRequested(preview.mapToItem(panel, Qt.rect(0, 0, preview.width, preview.height)))
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: panel.settings
        clip: true

        IconButton {
            x: 10; y: 12
            tones: panel.tones
            glyphName: panel.settingsPage === 0 ? "close" : "back"
            text: panel.settingsPage === 0 ? "Закрыть настройки" : "Назад"
            onClicked: if (panel.settingsPage === 0) panel.closeRequested(); else panel.sectionSelected(0)
        }

        Text {
            x: 53; y: 17
            text: panel.settingsPage === 0 ? "Настройки" : "Движение"
            color: panel.tones.ink
            font.family: panel.tones.family
            font.weight: Font.DemiBold
            font.pixelSize: 21
        }

        Item {
            x: 16 - fold.value * panel.width
            y: 75
            width: Math.max(1, panel.width - 32)
            height: 49
            Rectangle { anchors.fill: parent; radius: 9; color: panel.tones.selection }
            Glyph { x: 12; y: 15; width: 19; height: 19; name: "settings"; ink: panel.tones.brand }
            Text {
                text: "Движение"; x: 42; anchors.verticalCenter: parent.verticalCenter
                color: panel.tones.ink; font.family: panel.tones.family; font.pixelSize: 14
            }
            Glyph { anchors.right: parent.right; anchors.rightMargin: 9; y: 15; width: 18; height: 18; name: "chevron"; ink: panel.tones.muted }
            TapHandler { objectName: "motionSettingsHandler"; onTapped: panel.sectionSelected(1) }
        }

        Item {
            x: 16 + (1 - fold.value) * panel.width
            y: 75
            width: Math.max(1, panel.width - 32)
            height: 57
            Rectangle { anchors.fill: parent; radius: 9; color: panel.tones.selection }
            Text {
                text: "Меньше движения"
                x: 11; width: parent.width - 63
                anchors.verticalCenter: parent.verticalCenter
                color: panel.tones.ink; font.family: panel.tones.family; font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            IconButton {
                anchors.right: parent.right; anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                tones: panel.tones; glyphName: panel.reduced ? "check" : "settings"
                text: "Меньше движения"; selected: panel.reduced
                onClicked: panel.reducedRequested(!panel.reduced)
            }
        }
    }
}
