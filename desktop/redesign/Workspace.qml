pragma ComponentBehavior: Bound

import QtQuick
import "DemoData.js" as Data

Item {
    id: desk
    required property Theme tones
    property bool reduced: false
    property var selected: Data.chats[0]
    property bool drawerOpen: false
    property bool profileOpen: false
    property bool settingsOpen: false
    property bool mediaOpen: false
    property bool contextOpen: false
    property int settingsPage: 0
    property int sentCount: 0
    property point contextPosition: Qt.point(0, 0)
    property rect thumbnail: Qt.rect(0, 0, 1, 1)
    property real chatTransition: 1
    readonly property real drawerAmount: drawerSlide.value
    readonly property real railWidth: tones.direction === 1 ? 61 : 0
    readonly property real inboxWidth: Math.max(241, Math.min(tones.direction === 2 ? 326 : 303, width * 0.29))
    readonly property real threadX: railWidth + inboxWidth
    readonly property real dock: tones.direction === 2 ? Math.max(0, Math.min(245, width - 920)) : 0
    readonly property real panelWidth: Math.max(242, Math.min(301, width * 0.27))
    readonly property real sideWidth: Math.max(dock, panelSize.value)
    readonly property real mainWidth: Math.max(270, width - threadX - (tones.direction === 0 ? 0 : sideWidth))
    signal reducedRequested(bool value)

    function choose(chat) {
        if (selected.key === chat.key)
            return
        const interrupted = chatMove.running
        selected = chat
        drawerOpen = false
        contextOpen = false
        if (!reduced) {
            chatMove.stop()
            if (!interrupted)
                chatTransition = 0
            chatMove.start()
        }
    }

    function openSearch() {
        inbox.openSearch()
    }

    function openSettings() {
        contextOpen = false
        drawerOpen = false
        profileOpen = false
        settingsPage = 0
        settingsOpen = true
    }

    function dismiss() {
        if (mediaOpen) mediaOpen = false
        else if (contextOpen) contextOpen = false
        else if (drawerOpen) drawerOpen = false
        else if (settingsOpen && settingsPage !== 0) settingsPage = 0
        else if (settingsOpen) settingsOpen = false
        else if (profileOpen) profileOpen = false
        else if (inbox.searching) inbox.closeSearch()
    }

    function showMedia(rect) {
        thumbnail = rect
        mediaOpen = true
        contextOpen = false
    }

    function showProfile() {
        contextOpen = false
        settingsOpen = false
        profileOpen = !profileOpen
    }

    function showContext(position) {
        contextPosition = position
        contextOpen = true
    }

    NumberAnimation on chatTransition {
        id: chatMove
        running: false
        to: 1
        duration: 325
        easing.type: Easing.OutCubic
    }

    SpringDriver { id: panelSize; target: desk.profileOpen || desk.settingsOpen ? desk.panelWidth : desk.dock; reduced: desk.reduced }
    SpringDriver { id: drawerSlide; target: desk.drawerOpen ? 1 : 0; reduced: desk.reduced }
    SpringDriver { id: mediaSlide; target: desk.mediaOpen ? 1 : 0; reduced: desk.reduced }
    SpringDriver { id: faceX; target: desk.profileOpen ? desk.width - desk.panelWidth + 26 : desk.threadX + 21; reduced: desk.reduced }
    SpringDriver { id: faceY; target: desk.profileOpen ? 76 : 15; reduced: desk.reduced }
    SpringDriver { id: faceSize; target: desk.profileOpen ? 70 : 36; reduced: desk.reduced }

    Item {
        id: background
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: desk.tones.canvas }

        Rectangle {
            visible: desk.railWidth > 0
            width: desk.railWidth
            height: parent.height
            color: desk.tones.rail

            Column {
                x: 10
                y: 13
                spacing: 9
                IconButton {
                    width: 40; height: 40
                    tones: desk.tones; glyphName: "chat"; text: "Чаты"
                    selected: desk.selected.key !== "saved" && !desk.settingsOpen
                    onClicked: desk.choose(Data.chats[0])
                }
                IconButton {
                    width: 40; height: 40
                    tones: desk.tones; glyphName: "bookmark"; text: "Избранное"
                    selected: desk.selected.key === "saved"
                    onClicked: desk.choose(Data.chats[5])
                }
                IconButton {
                    width: 40; height: 40
                    tones: desk.tones; glyphName: "settings"; text: "Настройки"
                    selected: desk.settingsOpen
                    onClicked: desk.openSettings()
                }
            }

            IconButton {
                x: 10
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 15
                width: 40; height: 40
                tones: desk.tones; glyphName: "account"; text: "Аккаунт"
                onClicked: desk.drawerOpen = !desk.drawerOpen
            }
        }

        Inbox {
            id: inbox
            x: desk.railWidth
            width: desk.inboxWidth
            height: desk.height
            tones: desk.tones
            selectedKey: desk.selected.key
            reduced: desk.reduced
            onChosen: chat => desk.choose(chat)
            onContextRequested: (position, chat) => {
                desk.choose(chat)
                desk.showContext(inbox.mapToItem(desk, position))
            }
        }

        Thread {
            id: thread
            x: desk.threadX
            width: desk.mainWidth
            height: desk.height
            tones: desk.tones
            chat: desk.selected
            turn: desk.chatTransition
            reduced: desk.reduced
            onProfileRequested: desk.showProfile()
            onMediaRequested: bounds => desk.showMedia(thread.mapToItem(desk, bounds))
            onMenuRequested: position => desk.showContext(thread.mapToItem(desk, position))
            onDraftSent: desk.sentCount++
        }

        Profile {
            id: details
            x: desk.width - width
            width: desk.sideWidth
            height: desk.height
            visible: width > 1
            tones: desk.tones
            chat: desk.selected
            open: desk.profileOpen
            settings: desk.settingsOpen
            settingsPage: desk.settingsPage
            reduced: desk.reduced
            onCloseRequested: { desk.profileOpen = false; desk.settingsOpen = false }
            onSectionSelected: index => desk.settingsPage = index
            onReducedRequested: value => desk.reducedRequested(value)
            onMediaRequested: bounds => desk.showMedia(details.mapToItem(desk, bounds))
        }

        Avatar {
            x: faceX.value; y: faceY.value
            width: faceSize.value; height: width
            portrait: desk.selected.portrait
            TapHandler { onTapped: desk.showProfile() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.06, 0.08, 0.10, Math.max(0, Math.min(1, drawerSlide.value)) * 0.23)
        visible: drawerSlide.value > 0.01
        z: 2
        TapHandler { onTapped: desk.drawerOpen = false }
    }

    Rectangle {
        id: drawer
        z: 3
        x: -width * (1 - drawerSlide.value)
        width: 281
        height: parent.height
        visible: drawerSlide.value > 0.001
        color: desk.tones.paper
        clip: true

        Rectangle { width: parent.width; height: 142; color: desk.tones.selection }
        Avatar { x: 24; y: 20; width: 55; height: 55; portrait: 4 }
        Text {
            x: 24; y: 84; text: "Лена Мартин"; color: desk.tones.ink
            font.family: desk.tones.family; font.pixelSize: 20; font.weight: Font.DemiBold
        }
        Text {
            x: 24; y: 111; text: "+1 202 555 0142"; color: desk.tones.muted
            font.family: desk.tones.family; font.pixelSize: 13
        }

        Column {
            y: 153
            width: parent.width
            spacing: 2
            Repeater {
                model: [
                    {id: "chats", text: "Переписки", glyphName: "chat"},
                    {id: "saved", text: "Избранное", glyphName: "bookmark"},
                    {id: "settings", text: "Настройки", glyphName: "settings"}
                ]
                delegate: Item {
                    id: drawerRow
                    required property var modelData
                    required property int index
                    objectName: "drawer-" + modelData.id
                    x: 13 + Math.min(15, 23 * (1 - drawerSlide.value) * (index + 1))
                    width: drawer.width - 26
                    height: 45
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.text
                    function select() {
                        if (drawerRow.modelData.id === "settings") desk.openSettings()
                        else {
                            desk.drawerOpen = false
                            desk.choose(drawerRow.modelData.id === "saved" ? Data.chats[5] : Data.chats[0])
                        }
                    }
                    Accessible.onPressAction: select()
                    Keys.onReturnPressed: select()
                    Rectangle {
                        anchors.fill: parent; radius: 8
                        color: drawerHover.hovered || drawerRow.activeFocus ? desk.tones.selection : "transparent"
                    }
                    Glyph {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        width: 19; height: 19; name: drawerRow.modelData.glyphName
                        ink: desk.tones.brand
                        weight: drawerHover.hovered ? 2 : 1.65
                    }
                    Text {
                        x: 43; anchors.verticalCenter: parent.verticalCenter
                        text: drawerRow.modelData.text; color: desk.tones.ink
                        font.family: desk.tones.family; font.pixelSize: 14
                    }
                    TapHandler { onTapped: drawerRow.select() }
                    HoverHandler { id: drawerHover; cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: desk.contextOpen
        z: 4
        onClicked: desk.contextOpen = false
    }

    SurfaceMenu {
        z: 5
        x: Math.max(8, Math.min(desk.width - width - 8, desk.contextPosition.x))
        y: Math.max(8, Math.min(desk.height - 155, desk.contextPosition.y))
        tones: desk.tones
        backdrop: background
        open: desk.contextOpen
        reduced: desk.reduced
        entries: [
            {glyphName: "account", label: "Открыть профиль", key: "profile"},
            {glyphName: "search", label: "Найти чат", key: "search"},
            {glyphName: "settings", label: "Настройки", key: "settings"}
        ]
        onChosen: key => {
            desk.contextOpen = false
            if (key === "profile") desk.showProfile()
            else if (key === "settings") desk.openSettings()
            else desk.openSearch()
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: mediaSlide.value > 0.001
        z: 6
        color: Qt.rgba(0.05, 0.08, 0.11, 0.94 * Math.max(0, Math.min(1, mediaSlide.value)))
        TapHandler { onTapped: desk.mediaOpen = false }
    }

    Image {
        id: large
        visible: mediaSlide.value > 0.001
        z: 7
        readonly property real t: Math.max(0, Math.min(1, mediaSlide.value))
        readonly property real frameWidth: Math.min(desk.width - 110, (desk.height - 105) * 900 / 560)
        readonly property real frameHeight: frameWidth * 560 / 900
        x: desk.thumbnail.x + ((desk.width - frameWidth) / 2 - desk.thumbnail.x) * t
        y: desk.thumbnail.y + ((desk.height - frameHeight) / 2 - desk.thumbnail.y) * t
        width: desk.thumbnail.width + (frameWidth - desk.thumbnail.width) * t
        height: desk.thumbnail.height + (frameHeight - desk.thumbnail.height) * t
        source: "assets/ridge.svg"
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(900, 560)
    }

    IconButton {
        objectName: "closeViewer"
        z: 8
        visible: mediaSlide.value > 0.4
        x: desk.width - 54; y: 16
        tones: desk.tones
        glyphName: "close"
        text: "Закрыть просмотр"
        selected: true
        ink: desk.tones.ink
        onClicked: desk.mediaOpen = false
    }
}
