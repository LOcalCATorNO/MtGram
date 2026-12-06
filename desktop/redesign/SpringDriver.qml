import QtQuick

Item {
    id: driver
    property real target: 0
    property bool reduced: false
    readonly property real value: spring.value
    readonly property bool active: spring.active
    property bool ready: false

    function sync() {
        if (reduced)
            spring.jump(target)
        else
            spring.retarget(target)
    }

    Component.onCompleted: {
        spring.jump(target)
        ready = true
    }
    onTargetChanged: if (ready) sync()
    onReducedChanged: if (ready) sync()

    SpringValue { id: spring }
    FrameAnimation {
        running: spring.active
        onTriggered: spring.advance(frameTime)
    }
}
