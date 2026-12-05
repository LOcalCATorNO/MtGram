pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0

    Flickable {
        id: list
        x: 1
        y: 1
        width: parent.width - 22
        height: parent.height - 2
        contentWidth: width
        contentHeight: samples.height
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: demo.profile === 2 ? 6000 : 1600
        maximumFlickVelocity: demo.profile === 2 ? 350 : 2600
        acceptedButtons: Qt.LeftButton
        clip: true
        activeFocusOnTab: true

        function scrollBy(pixels: real) {
            cancelFlick()
            contentY = Math.max(0, Math.min(contentHeight - height, contentY + pixels))
        }

        Keys.onDownPressed: scrollBy(58)
        Keys.onUpPressed: scrollBy(-58)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                scrollBy(height * (event.key === Qt.Key_PageDown ? 0.8 : -0.8))
                event.accepted = true
            }
        }

        Column {
            id: samples
            width: list.width

            Repeater {
                model: 36
                Rectangle {
                    id: row
                    required property int index
                    width: samples.width
                    height: 58
                    color: index % 2 === 0 ? "#1b2219" : "#171d16"

                    Text {
                        x: 28
                        anchors.verticalCenter: parent.verticalCenter
                        text: ("0" + (row.index + 1)).slice(-2)
                        color: "#a9bf91"
                        font.family: "Consolas"
                        font.pixelSize: 16
                    }

                    Rectangle {
                        x: 81
                        anchors.verticalCenter: parent.verticalCenter
                        width: (row.width - 115) * (0.28 + (row.index * 29 % 53) / 78)
                        height: 3
                        color: row.index % 4 === 0 ? "#a5c170" : "#546449"
                    }
                }
            }
        }
    }

    Item {
        id: track
        width: 18
        height: parent.height - 12
        anchors.right: parent.right
        anchors.rightMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        readonly property real range: Math.max(0, list.contentHeight - list.height)

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 2
            height: parent.height
            color: "#364330"
        }
        Rectangle {
            id: thumb
            y: track.range > 0 ? (track.height - height) * list.contentY / track.range : 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: barDrag.active || barHover.hovered ? 9 : 5
            height: Math.max(26, track.height * Math.min(1, list.height / list.contentHeight))
            radius: width / 2
            color: "#b8da89"
        }

        function moveTo(pointerY: real, offset: real) {
            list.cancelFlick()
            const travel = track.height - thumb.height
            if (travel > 0)
                list.contentY = track.range * Math.max(0, Math.min(1, (pointerY - offset) / travel))
        }

        function touchesThumb(pointerY: real): bool {
            return pointerY >= thumb.y && pointerY <= thumb.y + thumb.height
        }

        HoverHandler { id: barHover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            onTapped: point => {
                if (!track.touchesThumb(point.position.y))
                    track.moveTo(point.position.y, thumb.height / 2)
            }
        }
        DragHandler {
            id: barDrag
            target: null
            property real grabOffset: 0
            onActiveChanged: {
                if (active) {
                    const initial = centroid.pressPosition.y
                    grabOffset = track.touchesThumb(initial) ? initial - thumb.y : thumb.height / 2
                    track.moveTo(centroid.position.y, grabOffset)
                }
            }
            onActiveTranslationChanged: if (active) track.moveTo(centroid.position.y, grabOffset)
        }
    }
}
