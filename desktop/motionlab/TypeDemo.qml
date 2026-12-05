pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: demo
    property int profile: 0
    property int mode: 0
    property real phase: 1
    readonly property var lines: ["ФОРМА", "В ДВИЖЕНИИ"]

    function segments(line) {
        if (mode === 0)
            return Array.from(line)
        if (mode === 1)
            return line.match(/\S+\s*/g)
        return [line]
    }

    function play() {
        if (profile === 2)
            return
        playback.stop()
        phase = 0
        playback.start()
    }

    onProfileChanged: {
        if (profile === 2) {
            playback.stop()
            phase = 1
        }
    }

    NumberAnimation on phase {
        id: playback
        running: false
        to: 1
        duration: demo.mode === 0 ? 1080 : 780
        easing.type: Easing.Linear
    }

    Column {
        x: 34
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -24

        Repeater {
            model: demo.lines
            Row {
                id: line
                required property string modelData
                required property int index

                Repeater {
                    model: demo.segments(line.modelData)
                    Item {
                        id: segment
                        required property string modelData
                        required property int index
                        readonly property real delay: line.index * 0.23 + index * (demo.mode === 0 ? 0.033 : 0.14)
                        readonly property real t: Math.max(0, Math.min(1, (demo.phase - delay) / 0.44))
                        readonly property real eased: 1 - Math.pow(1 - t, 3)
                        width: letters.implicitWidth
                        height: letters.implicitHeight
                        clip: true

                        Text {
                            id: letters
                            text: segment.modelData.replace(/ /g, "\u00a0")
                            color: line.index === 0 ? "#e5e9db" : "#d9fb9a"
                            font.pixelSize: Math.min(86, (demo.width - 68) / 8.6)
                            font.weight: Font.Black
                            font.letterSpacing: -1.5
                            y: demo.mode === 3 ? 0 : segment.height * (1 - segment.eased)
                            x: demo.mode === 3 ? -segment.width * (1 - segment.eased) : 0
                        }
                    }
                }
            }
        }
    }

    Row {
        x: 25
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        spacing: 6
        Repeater {
            model: ["Буквы", "Слова", "Строки", "Маска"]
            LabButton {
                required property int index
                required property string modelData
                text: modelData
                implicitWidth: Math.max(70, (demo.width - 80) / 6)
                selected: demo.mode === index
                onClicked: {
                    demo.mode = index
                    demo.play()
                }
            }
        }
        LabButton {
            text: "Повторить"
            iconSource: "icons/rotate-ccw.svg"
            enabled: demo.profile !== 2
            onClicked: demo.play()
        }
    }
}
