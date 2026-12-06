import QtQuick

QtObject {
    property int direction: 0

    readonly property color paper: ["#eee8df", "#171d1a", "#101f32"][direction]
    readonly property color panel: ["#faf6ef", "#202923", "#192d45"][direction]
    readonly property color art: ["#dfd2c3", "#273429", "#233e59"][direction]
    readonly property color line: ["#cdbcad", "#4b5c4d", "#405b77"][direction]
    readonly property color ink: ["#281a15", "#e7ece1", "#ebf2fa"][direction]
    readonly property color muted: ["#674f47", "#a6b5a4", "#aec6de"][direction]
    readonly property color accent: ["#8b342b", "#d0e08b", "#a8dbff"][direction]
    readonly property color accentInk: ["#fff7ef", "#1a2114", "#102235"][direction]
    readonly property color errorInk: ["#982921", "#ffc2ab", "#ffb5ab"][direction]
    readonly property string family: direction === 1 ? "Consolas" : "Segoe UI Variable"
    readonly property string displayFamily: direction === 0 ? "Georgia" : family
}
