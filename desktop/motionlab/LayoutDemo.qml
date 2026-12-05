pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0
    property int expanded: -1
    readonly property var specimens: [
        {title: "Призма", detail: "Преломление света", icon: "aperture", color: "#bddd91"},
        {title: "Контур", detail: "Геометрия пути", icon: "scan-line", color: "#a4bf9e"},
        {title: "Орбита", detail: "Пружинное движение", icon: "infinity", color: "#d0bf8c"}
    ]

    function choose(index: int) {
        expanded = expanded === index ? -1 : index
    }

    Item {
        id: field
        anchors.fill: parent
        anchors.margins: 24
        anchors.bottomMargin: 72

        Repeater {
            model: demo.specimens
            Rectangle {
                id: specimen
                required property int index
                required property var modelData
                property bool initialized: false
                readonly property bool featured: index === demo.expanded
                readonly property bool flat: demo.profile === 2
                readonly property int peers: index - (index > demo.expanded ? 1 : 0)
                readonly property real slot: (field.width - 22) / 3
                readonly property rect destination: {
                    if (demo.expanded < 0)
                        return Qt.rect(index * (slot + 11), 0, slot, field.height)
                    if (featured)
                        return Qt.rect(0, 0, field.width * 0.70, field.height)
                    return Qt.rect(field.width * 0.73, peers * (field.height + 12) / 2,
                                   field.width * 0.27, (field.height - 12) / 2)
                }

                x: geometry.value.x
                y: geometry.value.y
                width: geometry.value.width
                height: geometry.value.height
                z: featured ? 2 : 1
                color: featured ? "#2a3623" : "#1c251a"
                border.color: activeFocus ? "#d9fb9a" : "#495741"
                clip: true
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.title
                Accessible.onPressAction: demo.choose(index)
                Keys.onReturnPressed: demo.choose(index)
                Keys.onSpacePressed: demo.choose(index)

                Component.onCompleted: {
                    geometry.jump(destination)
                    initialized = true
                }
                onDestinationChanged: {
                    if (initialized) {
                        if (flat || geometry.value.width <= 0 || geometry.value.height <= 0)
                            geometry.jump(destination)
                        else
                            geometry.retarget(destination)
                    }
                }
                onFlatChanged: if (initialized && flat) geometry.jump(destination)

                SpringRect { id: geometry }
                FrameAnimation {
                    running: geometry.active
                    onTriggered: geometry.advance(frameTime)
                }

                Image {
                    source: "icons/" + specimen.modelData.icon + ".svg"
                    width: Math.min(200, specimen.width * 0.48, specimen.height * 0.46)
                    height: width
                    sourceSize: Qt.size(200, 200)
                    x: (parent.width - width) / 2
                    y: (parent.height - height) * 0.39
                }

                Column {
                    x: Math.min(22, parent.width * 0.1)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.min(20, parent.height * 0.1)
                    spacing: 3
                    Text {
                        color: specimen.modelData.color
                        text: specimen.modelData.title
                        font.pixelSize: Math.min(30, Math.max(15, specimen.width / 12))
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: specimen.featured && specimen.width > field.width * 0.5
                        color: "#bbc5ad"
                        text: specimen.modelData.detail
                        font.pixelSize: 13
                    }
                }

                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: demo.choose(specimen.index) }
            }
        }
    }

    LabButton {
        x: 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 19
        text: demo.expanded >= 0 ? "К сетке" : "Открыть призму"
        iconSource: demo.expanded >= 0 ? "icons/layers.svg" : "icons/arrow-up-right.svg"
        onClicked: demo.choose(demo.expanded >= 0 ? demo.expanded : 0)
    }
}
