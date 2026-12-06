pragma ComponentBehavior: Bound

import QtQuick
import "DemoData.js" as Data

Item {
    id: thread
    required property Theme tones
    required property var chat
    property bool reduced: false
    property real turn: 1
    property var sent: ({})
    property bool ready: false
    property bool attachmentOpen: false
    property bool pinned: true
    property string flying: ""
    property real flight: 1
    property bool firstPage: true
    readonly property ListModel messages: firstPage ? firstModel : secondModel
    readonly property ListModel departing: firstPage ? secondModel : firstModel
    readonly property bool transcript: tones.direction === 1
    readonly property int headerHeight: tones.direction === 1 ? 61 : 66
    readonly property real readingWidth: Math.min(width - 34, transcript ? 800 : tones.direction === 0 ? 696 : 628)
    readonly property real inset: (width - readingWidth) / 2
    signal profileRequested
    signal mediaRequested(rect bounds)
    signal menuRequested(point position)
    signal draftSent

    function reload() {
        firstPage = !firstPage
        messages.clear()
        for (const entry of (Data.threads[chat.key] || []).concat(sent[chat.key] || []))
            messages.append(entry)
        attachmentOpen = false
        flying = ""
        history.positionViewAtBeginning()
    }

    function send() {
        const body = draft.text.trim()
        if (!body)
            return
        const entry = {author: "Вы", time: "14:34", text: body, out: true, media: false}
        const next = Object.assign({}, sent)
        next[chat.key] = (next[chat.key] || []).concat([entry])
        sent = next
        draft.clear()
        flying = body
        flight = reduced ? 1 : 0
        messages.append(entry)
        history.positionViewAtEnd()
        if (!reduced)
            flightMove.restart()
        draftSent()
    }

    onChatChanged: if (ready) reload()
    Component.onCompleted: {
        ready = true
        reload()
    }

    NumberAnimation on flight {
        id: flightMove
        running: false
        to: 1
        duration: 370
        easing.type: Easing.OutCubic
    }

    SpringDriver {
        id: attachOpen
        target: thread.attachmentOpen ? 1 : 0
        reduced: thread.reduced
    }

    ListModel { id: firstModel }
    ListModel { id: secondModel }
    Rectangle { anchors.fill: parent; color: thread.tones.thread }

    Rectangle {
        id: header
        width: parent.width
        height: thread.headerHeight
        color: thread.tones.paper

        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: thread.tones.stroke }

        Item {
            id: who
            objectName: "openProfile"
            x: 65; y: 9
            width: parent.width - x - 53; height: parent.height - 18
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: thread.chat.name
            Accessible.onPressAction: thread.profileRequested()
            Keys.onReturnPressed: thread.profileRequested()

            Text {
                x: 1 + (1 - thread.turn) * 9
                y: 2
                width: parent.width - 6
                text: thread.chat.name
                color: thread.tones.ink
                font.family: thread.tones.family
                font.pixelSize: thread.transcript ? 16 : 19
                font.weight: Font.DemiBold
                font.letterSpacing: -0.3
                elide: Text.ElideRight
            }
            Text {
                x: 2; y: thread.transcript ? 26 : 29
                width: parent.width - 7
                text: thread.chat.note
                color: thread.tones.muted
                font.family: thread.tones.family
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: thread.profileRequested() }
        }

        IconButton {
            id: more
            objectName: "threadMenu"
            anchors.right: parent.right; anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            tones: thread.tones; glyphName: "more"; text: "Действия чата"
            onClicked: thread.menuRequested(more.mapToItem(thread, Qt.point(width - 13, height)))
        }
    }

    Rectangle {
        id: pinbar
        x: thread.transcript ? 0 : thread.inset
        y: header.height + (thread.transcript ? 0 : 11)
        width: parent.width - x * 2
        height: visible ? 37 : 0
        visible: thread.chat.key === "mira" && thread.pinned
        color: thread.tones.selection
        radius: thread.transcript ? 0 : 8

        Glyph { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "pin"; ink: thread.tones.brand }
        Text {
            x: 35; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 70
            text: "В субботу, 10:00 · старая пристань"
            color: thread.tones.ink; font.family: thread.tones.family; font.pixelSize: 12
            elide: Text.ElideRight
        }
        IconButton {
            anchors.right: parent.right; anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            tones: thread.tones; glyphName: "close"; text: "Скрыть закреплённое сообщение"
            onClicked: thread.pinned = false
        }
    }

    Item {
        id: viewport
        y: pinbar.visible ? pinbar.y + pinbar.height + 8 : header.height + 12
        width: parent.width
        height: Math.max(0, composer.y - y - 10)
        clip: true

        ListView {
            x: thread.inset - viewport.width * thread.turn
            width: thread.readingWidth
            height: viewport.height
            model: thread.departing
            delegate: bubbles
            header: Item { width: 1; height: 30 }
            spacing: thread.transcript ? 3 : 8
            visible: thread.turn < 1 && count > 0
            enabled: false
        }

        ListView {
            id: history
            x: thread.inset + viewport.width * (1 - thread.turn)
            width: thread.readingWidth
            height: viewport.height
            spacing: thread.transcript ? 3 : 8
            model: thread.messages
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            header: Item {
                width: history.width
                height: 30
                Text {
                    anchors.centerIn: parent
                    text: "Сегодня"
                    color: thread.tones.faint
                    font.family: thread.tones.family
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                }
            }

            delegate: bubbles
        }

        Component {
          id: bubbles
          Item {
                id: row
                required property int index
                required property string author
                required property string time
                required property string text
                required property bool out
                required property bool media
                width: history.width
                height: bubble.height
                opacity: thread.flight < 1 && row.index === thread.messages.count - 1 && row.out && row.text === thread.flying ? 0 : 1

                Rectangle {
                    id: bubble
                    x: row.out && !thread.transcript ? row.width - width : thread.transcript ? 44 : 0
                    width: thread.transcript ? row.width - 44 : Math.min(row.width * 0.79,
                        row.media ? 347 : Math.max(128, body.implicitWidth + 26))
                    height: content.height + (thread.transcript ? 11 : 17)
                    color: thread.transcript ? "transparent" : row.out ? thread.tones.outgoing : thread.tones.paper
                    radius: thread.transcript ? 0 : 12

                    Column {
                        id: content
                        x: 12; y: thread.transcript ? 3 : 7
                        width: parent.width - 24
                        spacing: 5

                        Row {
                            visible: thread.transcript
                            spacing: 9
                            Text {
                                text: row.author; font.family: thread.tones.family; font.pixelSize: 12
                                font.weight: Font.DemiBold; color: thread.tones.ink
                            }
                            Text {
                                text: row.time; color: thread.tones.faint
                                font.family: thread.tones.family; font.pixelSize: 11; font.features: ({ "tnum": 1 })
                            }
                        }

                        Image {
                            id: picture
                            objectName: row.media ? "messageMedia" : ""
                            visible: row.media
                            source: row.media ? "assets/ridge.svg" : ""
                            sourceSize: Qt.size(900, 560)
                            width: Math.min(content.width, 315)
                            height: visible ? width * 560 / 900 : 0
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler {
                                onTapped: thread.mediaRequested(picture.mapToItem(thread, Qt.rect(0, 0, picture.width, picture.height)))
                            }
                        }

                        Text {
                            id: body
                            width: parent.width
                            text: row.text
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font.family: thread.tones.family
                            font.pixelSize: thread.transcript ? 13 : 14
                            lineHeight: 1.17
                            color: thread.tones.ink
                        }

                        Row {
                            visible: !thread.transcript
                            anchors.right: parent.right
                            spacing: 4
                            Text {
                                text: row.time
                                color: thread.tones.faint
                                font.family: thread.tones.family; font.pixelSize: 10; font.features: ({ "tnum": 1 })
                            }
                            Glyph {
                                visible: row.out
                                width: 12; height: 12
                                name: "check"; ink: thread.tones.brand
                                progress: thread.flight
                            }
                        }
                    }

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: point => thread.menuRequested(bubble.mapToItem(thread, point.position))
                    }
                }

                Avatar {
                    x: 2; y: 4; width: 30; height: 30
                    visible: thread.transcript
                    portrait: row.out ? 4 : thread.chat.portrait
                }
          }
        }
    }

    Rectangle {
        id: composer
        x: thread.inset
        y: thread.height - height - 15
        width: thread.readingWidth
        height: 48
        radius: thread.transcript ? 8 : 13
        color: thread.tones.paper
        border.color: thread.tones.stroke

        IconButton {
            objectName: "attachmentButton"
            x: 6; anchors.verticalCenter: parent.verticalCenter
            tones: thread.tones; glyphName: "attach"; text: "Вложения"
            selected: thread.attachmentOpen
            onClicked: thread.attachmentOpen = !thread.attachmentOpen
        }

        Text {
            x: 47; anchors.verticalCenter: parent.verticalCenter
            text: "Написать сообщение…"
            visible: !draft.text
            color: thread.tones.faint; font.family: thread.tones.family; font.pixelSize: 14
        }

        TextInput {
            id: draft
            objectName: "composerField"
            x: 47
            width: parent.width - x - 54; height: parent.height
            color: thread.tones.ink; selectionColor: thread.tones.selection
            font.family: thread.tones.family; font.pixelSize: 14
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            Accessible.name: "Сообщение"
            onAccepted: thread.send()
        }

        IconButton {
            objectName: "sendButton"
            anchors.right: parent.right; anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            tones: thread.tones; glyphName: "send"; text: "Отправить"
            selected: draft.text.length > 0
            ink: thread.tones.brand
            morph: thread.flight < 1 ? thread.flight : 0
            onClicked: thread.send()
        }
    }

    Rectangle {
        x: composer.x
        y: composer.y - height - 7
        width: 191
        height: Math.max(0, attachOpen.value * 43)
        visible: height > 1
        clip: true
        radius: 8
        color: thread.tones.paper
        border.color: thread.tones.stroke
        Glyph { x: 10; y: 12; width: 17; height: 17; name: "image"; ink: thread.tones.brand }
        Text {
            x: 36; y: 12; text: "Открыть иллюстрацию"; color: thread.tones.ink
            font.family: thread.tones.family; font.pixelSize: 12
        }
        TapHandler {
            onTapped: {
                thread.attachmentOpen = false
                thread.mediaRequested(Qt.rect(composer.x, composer.y - 100, 145, 90))
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    Rectangle {
        visible: thread.flight < 1 && thread.flying.length > 0
        z: 3
        readonly property real t: thread.flight
        x: composer.x + 45 + (composer.width - width - 49) * t
        y: composer.y + 7 - 68 * t
        width: Math.min(composer.width - 50, airText.implicitWidth + 24)
        height: 34 + 9 * t
        radius: 3 + 9 * t
        color: Qt.tint(thread.tones.paper, Qt.rgba(thread.tones.outgoing.r, thread.tones.outgoing.g, thread.tones.outgoing.b, t))
        Text {
            id: airText
            x: 12; width: parent.width - 24
            anchors.verticalCenter: parent.verticalCenter
            text: thread.flying
            color: thread.tones.ink; font.family: thread.tones.family; font.pixelSize: 14
            textFormat: Text.PlainText; elide: Text.ElideRight
        }
    }
}
