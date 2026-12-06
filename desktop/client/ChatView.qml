pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import MtGram.Backend

Item {
    id: view
    required property Telegram backend
    required property Appearance appearance
    readonly property var chatRows: JSON.parse(backend.chats)
    readonly property var messageRows: JSON.parse(backend.messages)

    Rectangle {
        id: sidebar
        width: Math.min(306, parent.width * 0.35)
        height: parent.height
        color: view.appearance.panel

        Text {
            x: 20
            y: 20
            text: "Чаты"
            color: view.appearance.ink
            font.family: view.appearance.displayFamily
            font.pixelSize: 24
        }

        Rectangle {
            width: 1
            height: parent.height
            anchors.right: parent.right
            color: view.appearance.line
        }

        ListView {
            id: chatList
            x: 1
            y: 63
            width: parent.width - 2
            height: parent.height - y
            clip: true
            model: view.chatRows

            delegate: Action {
                required property var modelData
                text: modelData.title + (modelData.unread > 0 ? "  ·  " + modelData.unread : "")
                width: chatList.width
                height: 50
                appearance: view.appearance
                primary: view.backend.selected === modelData.id
                reduced: view.backend.reduced
                onClicked: view.backend.openChat(modelData.id)
            }
        }
    }

    Text {
        x: sidebar.width + 23
        y: 20
        width: view.width - x - 23
        text: view.backend.title || (view.chatRows.length ? "Выберите чат" : "Нет загруженных чатов")
        color: view.appearance.ink
        font.family: view.appearance.displayFamily
        font.pixelSize: 24
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    ListView {
        id: history
        x: sidebar.width + 18
        y: 60
        width: Math.max(0, view.width - x - 18)
        height: Math.max(0, composer.y - y - 10)
        clip: true
        spacing: 6
        model: view.messageRows
        onCountChanged: {
            if (!moving && (atYEnd || count <= 50))
                positionViewAtEnd()
            receipt.restart()
        }
        onContentYChanged: receipt.restart()

        Timer {
            id: receipt
            interval: 180
            onTriggered: {
                if (!view.visible || !view.enabled || !view.Window.window?.active)
                    return
                const ids = []
                for (let i = 0; i < history.count; ++i) {
                    const item = history.itemAtIndex(i)
                    if (item && item.y + item.height > history.contentY
                            && item.y < history.contentY + history.height)
                        ids.push(view.messageRows[i].id)
                }
                if (ids.length > 0)
                    view.backend.markVisible(view.backend.selected, JSON.stringify(ids))
            }
        }

        delegate: Item {
            id: row
            required property var modelData
            width: history.width
            height: message.implicitHeight + 20

            Rectangle {
                x: row.modelData.out ? parent.width - width : 0
                width: message.width + 22
                height: parent.height
                color: row.modelData.out ? view.appearance.art : view.appearance.panel
                border.color: view.appearance.line

                Text {
                    id: message
                    x: 11
                    y: 10
                    width: Math.min(implicitWidth, history.width * 0.75)
                    text: row.modelData.text + (row.modelData.delivery === "pending" ? "  …"
                        : row.modelData.delivery === "failed" ? "  ·  Не отправлено" : "")
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: view.appearance.ink
                    font.family: view.appearance.family
                    font.pixelSize: 15
                }
            }
        }
    }

    Text {
        x: history.x + 5
        y: history.y + 10
        text: view.backend.loading ? "Загрузка сообщений…" : view.backend.error
        visible: text.length > 0
        color: view.backend.loading ? view.appearance.muted : view.appearance.errorInk
        font.pixelSize: 14
        textFormat: Text.PlainText
    }

    Row {
        id: composer
        x: sidebar.width + 18
        y: view.height - height - 19
        width: Math.max(0, view.width - x - 18)
        height: 42
        spacing: 8
        visible: view.backend.selected !== "0"

        function send() {
            if (view.backend.sendText(view.backend.selected, draft.text))
                draft.clear()
        }

        Rectangle {
            width: Math.max(0, composer.width - send.width - composer.spacing)
            height: composer.height
            color: view.appearance.panel
            border.color: draft.activeFocus ? view.appearance.accent : view.appearance.line
            TextInput {
                id: draft
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                color: view.appearance.ink
                clip: true
                font.pixelSize: 16
                maximumLength: 4096
                verticalAlignment: TextInput.AlignVCenter
                Accessible.name: "Сообщение"
                onAccepted: composer.send()
            }
        }

        Action {
            id: send
            height: composer.height
            text: "Отправить"
            appearance: view.appearance
            primary: true
            enabled: draft.text.trim().length > 0
            reduced: view.backend.reduced
            onClicked: composer.send()
        }
    }

    Connections {
        target: view.backend
        function onSelectedChanged() { draft.clear(); receipt.restart() }
    }
    Connections {
        target: view.Window.window
        function onActiveChanged() { receipt.restart() }
    }
}
