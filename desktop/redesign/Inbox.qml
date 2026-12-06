pragma ComponentBehavior: Bound

import QtQuick
import "DemoData.js" as Data

Item {
    id: inbox
    required property Theme tones
    required property string selectedKey
    property bool reduced: false
    property bool searching: false
    property string folder: "Все"
    readonly property string query: search.text.trim().toLocaleLowerCase()
    readonly property var visibleChats: Data.chats.filter(chat => {
        if (folder === "Непрочитанные" && chat.unread === 0)
            return false
        if (folder === "Работа" && chat.group !== "Работа")
            return false
        return (chat.name + " " + chat.excerpt).toLocaleLowerCase().includes(query)
    })
    readonly property int selectedIndex: visibleChats.findIndex(chat => chat.key === selectedKey)
    readonly property real itemsTop: tones.direction === 1 ? 103 : 121

    signal chosen(var chat)
    signal contextRequested(point position, var chat)

    function openSearch() {
        searching = true
        search.forceActiveFocus()
    }

    function closeSearch() {
        search.clear()
        searching = false
    }

    function emphasized(value) {
        const escape = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const index = value.toLocaleLowerCase().indexOf(query)
        if (!query || index < 0)
            return escape(value)
        return escape(value.slice(0, index)) + '<b>' + escape(value.slice(index, index + query.length))
            + '</b>' + escape(value.slice(index + query.length))
    }

    Rectangle { anchors.fill: parent; color: inbox.tones.paper }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: inbox.tones.stroke }

    Text {
        x: 20
        y: inbox.tones.direction === 1 ? 11 : 17
        text: inbox.tones.direction === 2 ? "Переписки" : "Чаты"
        color: inbox.tones.ink
        font.family: inbox.tones.family
        font.pixelSize: inbox.tones.direction === 1 ? 21 : 30
        font.weight: Font.DemiBold
        font.letterSpacing: -0.65
        visible: searchWidth.value < 100
    }

    SpringDriver {
        id: searchWidth
        target: inbox.searching ? inbox.width - 35 : 35
        reduced: inbox.reduced
    }
    SpringDriver { id: searchMorph; target: inbox.searching ? 1 : 0; reduced: inbox.reduced }

    Rectangle {
        x: inbox.width - width - 18
        y: inbox.tones.direction === 1 ? 9 : 18
        width: Math.max(35, searchWidth.value)
        height: 35
        color: inbox.searching ? inbox.tones.canvas : "transparent"
        radius: 11
        clip: true

        TextInput {
            id: search
            objectName: "chatSearch"
            x: 11
            width: Math.max(0, parent.width - 48)
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            color: inbox.tones.ink
            font.family: inbox.tones.family
            font.pixelSize: 14
            visible: inbox.searching
            selectByMouse: true
            Accessible.name: "Поиск по перепискам"
        }
        Text {
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            text: "Поиск по чатам"
            color: inbox.tones.muted
            font.family: inbox.tones.family
            font.pixelSize: 13
            visible: inbox.searching && !search.text && parent.width > 145
        }
        IconButton {
            objectName: "searchButton"
            anchors.right: parent.right
            tones: inbox.tones
            text: inbox.searching ? "Закрыть поиск" : "Поиск"
            glyphName: "search"
            morph: searchMorph.value
            onClicked: if (inbox.searching) inbox.closeSearch(); else inbox.openSearch()
        }
    }

    Row {
        x: 18
        y: inbox.tones.direction === 1 ? 55 : 70
        spacing: 15
        Repeater {
            model: ["Все", "Работа", "Непрочитанные"]
            delegate: Item {
                id: tab
                required property string modelData
                width: label.implicitWidth + 3
                height: 31
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData
                Accessible.onPressAction: inbox.folder = modelData
                Keys.onReturnPressed: inbox.folder = modelData
                Text {
                    id: label
                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.modelData
                    color: inbox.folder === tab.modelData ? inbox.tones.brand : inbox.tones.muted
                    font.family: inbox.tones.family
                    font.pixelSize: 12
                    font.weight: inbox.folder === tab.modelData ? Font.DemiBold : Font.Normal
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: inbox.folder === tab.modelData ? 2 : 0
                    color: inbox.tones.brand
                }
                TapHandler { onTapped: inbox.folder = tab.modelData }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }

    SpringDriver {
        id: cursor
        target: Math.max(0, inbox.selectedIndex) * inbox.tones.rowHeight
        reduced: inbox.reduced
    }

    ListView {
        id: list
        y: inbox.itemsTop
        width: parent.width
        height: parent.height - y
        clip: true
        model: inbox.visibleChats
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true

        Rectangle {
            parent: list.contentItem
            x: inbox.tones.direction === 1 ? 0 : 9
            y: cursor.value + 2
            width: list.width - (inbox.tones.direction === 1 ? 1 : 18)
            height: inbox.tones.rowHeight - 4
            radius: inbox.tones.direction === 1 ? 0 : 11
            color: inbox.tones.selection
            visible: inbox.selectedIndex >= 0
            Rectangle {
                height: parent.height * 0.56; width: 3
                anchors.verticalCenter: parent.verticalCenter
                radius: 1.5
                color: inbox.tones.brand
            }
        }

        delegate: Item {
            id: row
            required property var modelData
            required property int index
            objectName: "chat-" + modelData.key
            width: list.width
            height: inbox.tones.rowHeight
            z: 1
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            Accessible.onPressAction: inbox.chosen(modelData)
            Keys.onReturnPressed: inbox.chosen(modelData)

            Rectangle {
                x: 9; width: parent.width - 18; height: parent.height
                radius: 9; color: inbox.tones.selection
                opacity: h.hovered && row.modelData.key !== inbox.selectedKey ? 0.42 : 0
            }

            Avatar {
                x: 19
                width: inbox.tones.direction === 1 ? 35 : 43
                height: width
                anchors.verticalCenter: parent.verticalCenter
                portrait: row.modelData.portrait
            }

            Text {
                x: inbox.tones.direction === 1 ? 64 : 73; y: row.height / 2 - 19
                width: parent.width - x - 60
                text: inbox.emphasized(row.modelData.name)
                textFormat: Text.StyledText
                elide: Text.ElideRight
                font.family: inbox.tones.family; font.pixelSize: 13; font.weight: Font.DemiBold
                color: inbox.tones.ink
            }

            Text {
                x: inbox.tones.direction === 1 ? 64 : 73; y: row.height / 2 + 3
                width: parent.width - x - 40
                text: inbox.emphasized(row.modelData.excerpt)
                textFormat: Text.StyledText
                elide: Text.ElideRight
                font.family: inbox.tones.family; font.pixelSize: 12
                color: inbox.tones.muted
            }

            Text {
                anchors.right: parent.right; anchors.rightMargin: 19
                y: row.height / 2 - 18
                text: row.modelData.time
                font.family: inbox.tones.family; font.pixelSize: 11
                font.features: ({ "tnum": 1 })
                color: inbox.tones.faint
            }

            Rectangle {
                visible: row.modelData.unread > 0
                anchors.right: parent.right; anchors.rightMargin: 19
                y: row.height / 2 + 2
                width: 17; height: 17; radius: 8.5
                color: inbox.tones.brand
                Text {
                    anchors.centerIn: parent
                    text: row.modelData.unread
                    font.family: inbox.tones.family; font.pixelSize: 10; font.weight: Font.DemiBold
                    color: inbox.tones.inverse
                }
            }

            HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: inbox.chosen(row.modelData) }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: point => inbox.contextRequested(row.mapToItem(inbox, point.position), row.modelData)
            }
        }
    }

    Text {
        anchors.top: list.top; anchors.topMargin: 22
        x: 20
        visible: inbox.visibleChats.length === 0
        text: "Совпадений нет"
        color: inbox.tones.muted
        font.family: inbox.tones.family
        font.pixelSize: 14
    }
}
