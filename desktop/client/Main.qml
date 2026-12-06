pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import MtGram.Backend

Window {
    id: window
    width: 1080
    height: 720
    minimumWidth: 820
    minimumHeight: 630
    visible: true
    title: "MtGram"
    color: tones.paper

    Telegram {
        id: client
        Component.onCompleted: client.start()
    }
    Appearance { id: tones; direction: client.direction }

    readonly property bool inChats: client.stage === "ready"
    readonly property string sessionStage: client.stage
    readonly property string sessionDiagnostic: client.error
    property real navigation: inChats ? 1 : 0

    Behavior on navigation {
        enabled: !client.reduced
        NumberAnimation { duration: 480; easing.type: Easing.InOutCubic }
    }

    Rectangle {
        id: header
        width: parent.width
        height: 62
        color: tones.paper
        z: 2

        Rectangle {
            width: parent.width
            height: 1
            anchors.bottom: parent.bottom
            color: tones.line
        }

        Text {
            x: 27
            anchors.verticalCenter: parent.verticalCenter
            text: "MtGram"
            color: tones.ink
            font.family: tones.displayFamily
            font.pixelSize: 27
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Repeater {
                model: ["Бумага", "Схема", "Север"]
                Action {
                    required property int index
                    required property string modelData
                    appearance: tones
                    primary: client.direction === index
                    reduced: client.reduced
                    text: modelData
                    onClicked: client.setAppearance(index, client.reduced)
                }
            }

            Action {
                appearance: tones
                reduced: client.reduced
                text: client.reduced ? "Меньше движения" : "Движение включено"
                onClicked: client.setAppearance(client.direction, !client.reduced)
            }
        }
    }

    Item {
        id: page
        width: parent.width
        y: header.height
        height: parent.height - y
        clip: true

        ChatView {
            width: page.width
            height: page.height
            visible: window.navigation > 0
            enabled: window.inChats
            x: page.width * (1 - window.navigation)
            backend: client
            appearance: tones
        }

        Item {
            id: login
            width: page.width
            height: page.height
            x: -page.width * window.navigation
            visible: window.navigation < 1

            readonly property bool reverse: tones.direction === 1
            readonly property real artWidth: width * (tones.direction === 2 ? 0.54 : 0.46)

            Courier {
                x: login.reverse ? login.width - width : 0
                width: login.artWidth
                height: login.height
                appearance: tones
                stage: client.stage
                typing: form.typing
                choosingCountry: form.choosingCountry
                reduced: client.reduced
                hasError: String(client.error).length > 0 && client.stage !== "failed"
            }

            AuthPanel {
                id: form
                x: login.reverse ? 0 : login.artWidth
                width: login.width - login.artWidth
                height: login.height
                backend: client
                appearance: tones
            }
        }
    }
}
