import QtQuick

Item {
    id: face
    required property int portrait

    Image {
        anchors.fill: parent
        source: "assets/portraits.svg"
        sourceClipRect: Qt.rect(face.portrait * 60, 0, 60, 60)
        fillMode: Image.Stretch
        smooth: true
    }
}
