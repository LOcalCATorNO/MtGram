import QtQuick

QtObject {
    required property int direction
    required property string family
    readonly property bool night: direction === 1
    readonly property color canvas: ["#eee8df", "#171b21", "#e7edf3"][direction]
    readonly property color bar: ["#f3ede4", "#1a1f26", "#edf3f7"][direction]
    readonly property color rail: ["#e6dfd3", "#15191e", "#dce6ee"][direction]
    readonly property color paper: ["#fbf8f2", "#232930", "#f7fbfd"][direction]
    readonly property color thread: ["#f7f3eb", "#1a2027", "#edf4f8"][direction]
    readonly property color stroke: ["#ded4c5", "#333d46", "#d3dfe9"][direction]
    readonly property color ink: ["#27231e", "#eef0ef", "#172b3b"][direction]
    readonly property color muted: ["#665c52", "#a9b5bf", "#51677a"][direction]
    readonly property color faint: ["#76695d", "#8d9ba6", "#61768a"][direction]
    readonly property color brand: ["#8b4432", "#f4ad70", "#2e5e8a"][direction]
    readonly property color inverse: ["#fffaf5", "#231910", "#f8fbff"][direction]
    readonly property color selection: ["#eadcd0", "#333039", "#d8e8f4"][direction]
    readonly property color outgoing: ["#e5e8db", "#2b373d", "#deebf6"][direction]
    readonly property color overlay: night ? "#ec282d34" : "#f4fcfaf6"
    readonly property string name: ["Берег", "Редакция", "Атлас"][direction]
    readonly property int rowHeight: [64, 56, 67][direction]
}
