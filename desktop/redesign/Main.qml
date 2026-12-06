pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window

Window {
    id: scene
    width: 1240
    height: 760
    minimumWidth: 760
    minimumHeight: 610
    visible: true
    title: "MtGram"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: paletteReview.canvas

    property int concept: 0
    property bool showAuth: false
    property bool reduced: false
    property bool nativeMaxHover: false
    readonly property int chromeHeight: 47
    readonly property int captionButtonWidth: 46
    readonly property string currentChat: desk.selected.name
    readonly property bool profileVisible: desk.profileOpen
    readonly property bool viewerVisible: desk.mediaOpen
    readonly property bool menuVisible: desk.drawerOpen
    readonly property bool settingsVisible: desk.settingsOpen
    readonly property string authState: login.step
    readonly property int sentCount: desk.sentCount
    readonly property real entrance: Math.max(0, Math.min(1, access.value))

    FontLoader { id: onest; source: "assets/fonts/Onest.ttf" }
    FontLoader { id: golos; source: "assets/fonts/GolosText.ttf" }
    FontLoader { id: manrope; source: "assets/fonts/Manrope.ttf" }
    Theme {
        id: paletteReview
        direction: scene.concept
        family: [onest.name, golos.name, manrope.name][scene.concept] || "Segoe UI"
    }
    SpringDriver { id: access; target: scene.showAuth ? 1 : 0; reduced: scene.reduced }

    Workspace {
        id: desk
        x: scene.width * (1 - 0.13) * scene.entrance
        y: scene.chromeHeight
        width: scene.width
        height: scene.height - y
        tones: paletteReview
        reduced: scene.reduced
        visible: scene.entrance < 0.999
        enabled: !scene.showAuth
        onReducedRequested: value => scene.reduced = value
    }

    Auth {
        id: login
        x: -scene.width * (1 - scene.entrance)
        y: scene.chromeHeight
        width: scene.width
        height: scene.height - y
        tones: paletteReview
        reduced: scene.reduced
        visible: scene.entrance > 0.001
        enabled: scene.showAuth
        onFinished: scene.showAuth = false
    }

    Rectangle {
        id: chrome
        width: parent.width
        height: scene.chromeHeight
        color: paletteReview.bar
        z: 2

        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: paletteReview.stroke }

        IconButton {
            objectName: "mainMenu"
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            tones: paletteReview
            glyphName: "menu"
            text: "Меню"
            ink: paletteReview.ink
            morph: desk.drawerAmount
            visible: !scene.showAuth
            onClicked: desk.drawerOpen = !desk.drawerOpen
        }

        Text {
            x: scene.showAuth ? 22 : 55
            anchors.verticalCenter: parent.verticalCenter
            text: "MtGram"
            color: paletteReview.ink
            font.family: paletteReview.family
            font.pixelSize: 18
            font.weight: Font.Bold
            font.letterSpacing: -0.5
        }

        Item {
            x: 139
            height: parent.height
            width: parent.width - x - scene.captionButtonWidth * 3

            DragHandler {
                target: null
                onActiveChanged: if (active) scene.startSystemMove()
            }
            TapHandler {
                onDoubleTapped: if (scene.visibility === Window.Maximized) scene.showNormal(); else scene.showMaximized()
            }
        }

        Row {
            anchors.right: parent.right
            height: parent.height

            IconButton {
                width: scene.captionButtonWidth; height: parent.height
                tones: paletteReview; glyphName: "minimize"; text: "Свернуть"
                onClicked: scene.showMinimized()
            }
            IconButton {
                width: scene.captionButtonWidth; height: parent.height
                tones: paletteReview; glyphName: scene.visibility === Window.Maximized ? "restore" : "maximize"
                text: scene.visibility === Window.Maximized ? "Восстановить" : "Развернуть"
                selected: scene.nativeMaxHover
                onClicked: if (scene.visibility === Window.Maximized) scene.showNormal(); else scene.showMaximized()
            }
            IconButton {
                width: scene.captionButtonWidth; height: parent.height
                tones: paletteReview; glyphName: "close"; text: "Закрыть"; danger: true
                onClicked: scene.close()
            }
        }
    }

    Shortcut { sequences: [StandardKey.Find]; enabled: !scene.showAuth; onActivated: desk.openSearch() }
    Shortcut { sequence: "Escape"; onActivated: if (scene.showAuth) login.back(); else desk.dismiss() }
}
