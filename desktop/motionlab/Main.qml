pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window

Window {
    id: lab
    objectName: "motionLab"
    width: 1160
    height: 760
    minimumWidth: 720
    minimumHeight: 560
    visible: true
    title: "MtGram · Motion Lab"
    color: "#171a16"

    property int currentScene: 0
    property int profileIndex: 0
    property bool profiling: false
    property real displayHz: 0
    property real switchProgress: 1
    readonly property bool effects: profileIndex !== 2
    readonly property color ink: "#e5e9db"
    readonly property color muted: "#a1a995"
    readonly property color accent: "#d9fb9a"
    readonly property int rail: width >= 960 ? 224 : 62
    readonly property var scenes: [
        {title: "Жидкое стекло", icon: "aperture", page: glass,
         instruction: "Двигайте указатель по сетке, чтобы изменить положение линзы и блик."},
        {title: "Пружина", icon: "infinity", page: springs,
         instruction: "Задайте новую цель до остановки, чтобы увидеть, как сохраняется скорость."},
        {title: "SVG и морфинг", icon: "scan-line", page: vectors,
         instruction: "Прорисуйте контур или измените его геометрию."},
        {title: "Анимация текста", icon: "type", page: typography,
         instruction: "Выберите единицу анимации и запустите раскрытие текста."},
        {title: "Общий элемент", icon: "layers", page: geometry,
         instruction: "Откройте любой образец, чтобы перестроить сцену."},
        {title: "Инерция", icon: "move", page: scrolling,
         instruction: "Прокрутите колесом, жестом или перетащите ползунок."},
        {title: "Контекстное меню", icon: "menu", page: contextMenu,
         instruction: "Откройте меню правой кнопкой мыши или кнопкой внизу."},
        {title: "Указатель", icon: "mouse-pointer-2", page: pointer,
         instruction: "Проведите указателем над поверхностью и нажмите на неё."},
        {title: "Пространство", icon: "arrow-up-right", page: sections,
         instruction: "Переключайтесь между плоскостями во время движения."}
    ]
    readonly property int sceneCount: scenes.length

    Component { id: glass; GlassDemo { profile: lab.profileIndex } }
    Component { id: springs; SpringDemo { profile: lab.profileIndex } }
    Component { id: vectors; VectorDemo { profile: lab.profileIndex } }
    Component { id: typography; TypeDemo { profile: lab.profileIndex } }
    Component { id: geometry; LayoutDemo { profile: lab.profileIndex } }
    Component { id: scrolling; ScrollDemo { profile: lab.profileIndex } }
    Component { id: contextMenu; MenuDemo { profile: lab.profileIndex } }
    Component { id: pointer; PointerDemo { profile: lab.profileIndex } }
    Component { id: sections; SpaceDemo { profile: lab.profileIndex } }

    function selectScene(index) {
        if (currentScene === index)
            return
        currentScene = index
        if (effects) {
            switchProgress = 0
            spatial.restart()
        }
    }

    function cycleProfile() {
        profileIndex = (profileIndex + 1) % 3
        if (!effects) {
            spatial.stop()
            switchProgress = 1
        }
    }

    NumberAnimation {
        id: spatial
        target: lab
        property: "switchProgress"
        to: 1
        duration: 300
        easing.type: Easing.OutCubic
    }

    Rectangle {
        width: lab.rail
        height: parent.height
        color: "#1d211b"

        Rectangle {
            width: 1
            height: parent.height
            anchors.right: parent.right
            color: "#32382c"
        }

        Text {
            x: 17
            y: 29
            text: lab.rail > 100 ? "MtGram" : "Mt"
            color: lab.accent
            font.pixelSize: lab.rail > 100 ? 27 : 21
            font.weight: Font.DemiBold
            font.letterSpacing: -1
        }

        Column {
            x: 10
            y: 109
            spacing: 6
            width: parent.width - 20

            Repeater {
                model: lab.scenes
                LabButton {
                    required property int index
                    required property var modelData
                    text: modelData.title
                    iconSource: "icons/" + modelData.icon + ".svg"
                    iconOnly: lab.rail < 100
                    width: parent.width
                    selected: lab.currentScene === index
                    onClicked: lab.selectScene(index)
                }
            }
        }

        Text {
            visible: lab.rail > 100
            x: 17
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 19
            text: "Графический движок"
            color: lab.muted
            font.pixelSize: 12
        }
    }

    Item {
        x: lab.rail
        width: parent.width - x
        height: parent.height

        Text {
            x: 26
            y: 32
            text: "Motion Lab"
            color: lab.ink
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 26
            y: 22
            spacing: 7

            LabButton {
                text: ["Полный", "Сбалансированный", "Эффекты выкл."][lab.profileIndex]
                iconSource: "icons/sliders-horizontal.svg"
                onClicked: lab.cycleProfile()
            }

            LabButton {
                text: "FPS"
                selected: lab.profiling
                onClicked: lab.profiling = !lab.profiling
            }
        }

        Text {
            x: 26
            y: 87
            text: lab.scenes[lab.currentScene].title
            color: lab.ink
            font.pixelSize: lab.width < 960 ? 39 : 55
            font.weight: Font.DemiBold
            font.letterSpacing: -1.6
        }

        Text {
            x: 27
            y: lab.width < 960 ? 140 : 157
            width: parent.width - 54
            text: lab.scenes[lab.currentScene].instruction
            color: lab.muted
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }

        Rectangle {
            id: stage
            x: 26
            y: lab.width < 960 ? 184 : 197
            width: parent.width - 52
            height: parent.height - y - 54
            color: "#10130f"
            border.color: "#3d4536"
            clip: true

            Loader {
                id: scene
                objectName: "sceneLoader"
                anchors.fill: parent
                anchors.margins: 1
                sourceComponent: lab.scenes[lab.currentScene].page
                transform: Rotation {
                    origin.x: scene.width / 2
                    origin.y: scene.height / 2
                    axis { x: 0; y: 1; z: 0 }
                    angle: -22 * (1 - lab.switchProgress)
                }
            }
        }

        Text {
            x: 26
            y: stage.y + stage.height + 16
            text: {
                if (!lab.profiling)
                    return "Motion Lab  /  Windows"
                if (meter.fps === 0)
                    return "Сбор кадров…"
                const hz = lab.displayHz > 0 ? lab.displayHz.toFixed(0) + " Гц" : "частота недоступна"
                return meter.fps.toFixed(0) + " FPS   /   " + meter.longestMs.toFixed(1) + " мс макс.   /   " + hz
            }
            color: lab.muted
            font.family: "Consolas"
            font.pixelSize: 12
        }
    }

    FrameStats {
        id: meter
        window: lab
        enabled: lab.profiling && lab.visible && lab.visibility !== Window.Minimized
    }
}
