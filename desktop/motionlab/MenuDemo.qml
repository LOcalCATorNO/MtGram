import QtQuick

Item {
    id: demo
    property int profile: 0
    property bool menuOpen: false
    property int angle: 0
    property real reveal: menuOpen ? 1 : 0

    function openAt(x: real, y: real) {
        menu.x = Math.max(8, Math.min(width - menu.width - 8, x))
        menu.y = Math.max(8, Math.min(height - menu.fullHeight - 8, y))
        menuOpen = true
    }

    function close() {
        menuOpen = false
        trigger.forceActiveFocus()
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => demo.openAt(point.position.x, point.position.y)
    }

    Rectangle {
        width: 122
        height: 122
        anchors.centerIn: parent
        color: "#425636"
        border.width: 2
        border.color: "#b9d985"
        rotation: demo.angle

        Behavior on rotation {
            enabled: demo.profile !== 2
            NumberAnimation { duration: 360; easing.type: Easing.OutBack }
        }

        Image {
            width: 44
            height: 44
            anchors.centerIn: parent
            source: "icons/aperture.svg"
            sourceSize: Qt.size(64, 64)
        }
    }

    LabButton {
        id: trigger
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        text: "Открыть меню"
        iconSource: "icons/menu.svg"
        onClicked: demo.openAt(x, y - menu.fullHeight - 5)
    }

    MouseArea {
        anchors.fill: parent
        visible: demo.menuOpen
        acceptedButtons: Qt.LeftButton
        onClicked: demo.close()
    }

    FocusScope {
        id: menu
        readonly property int fullHeight: 105
        width: 174
        height: Math.round(fullHeight * demo.reveal)
        visible: height > 0
        enabled: demo.menuOpen
        clip: true
        onVisibleChanged: if (visible && demo.menuOpen) rotate.forceActiveFocus()
        Keys.onEscapePressed: demo.close()

        Rectangle {
            width: parent.width
            height: menu.fullHeight
            color: "#232b20"
            border.color: "#647758"
            radius: 5
        }

        Column {
            x: 7
            y: 7
            spacing: 5
            LabButton {
                id: rotate
                width: menu.width - 14
                text: "Повернуть"
                iconSource: "icons/rotate-ccw.svg"
                onClicked: {
                    demo.angle += 45
                    demo.close()
                }
                KeyNavigation.down: reset
                KeyNavigation.tab: reset
            }
            LabButton {
                id: reset
                width: rotate.width
                text: "Сбросить"
                iconSource: "icons/crosshair.svg"
                onClicked: {
                    demo.angle = 0
                    demo.close()
                }
                KeyNavigation.up: rotate
                KeyNavigation.tab: rotate
            }
        }
    }

    Behavior on reveal {
        enabled: demo.profile !== 2
        NumberAnimation { duration: demo.menuOpen ? 235 : 150; easing.type: Easing.OutCubic }
    }
}
