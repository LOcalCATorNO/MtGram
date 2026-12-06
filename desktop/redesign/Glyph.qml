import QtQuick
import QtQuick.Shapes

Item {
    id: glyph
    required property string name
    property color ink: "#20242b"
    property real progress: 0
    property real weight: 1.65
    implicitWidth: 20
    implicitHeight: 20

    readonly property var paths: ({
        settings: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z M20.5 10.1l-1.6-.6-.9-1.5.3-1.7-1.9-1.1-1.4 1.1h-1.8L12 4.8h-2.2l-.7 1.5H7.3L6 5.2 4.1 6.3l.3 1.7-.9 1.5-1.6.6v2.2l1.6.6.9 1.5-.3 1.7L6 17.2l1.3-1.1h1.8l.7 1.5H12l.7-1.5h1.8l1.4 1.1 1.9-1.1-.3-1.7.9-1.5 1.6-.6Z",
        close: "M18 6 6 18 M6 6 18 18",
        minimize: "M5 12h14",
        maximize: "M8 3H5a2 2 0 0 0-2 2v3 M16 3h3a2 2 0 0 1 2 2v3 M21 16v3a2 2 0 0 1-2 2h-3 M8 21H5a2 2 0 0 1-2-2v-3",
        restore: "M8 3h11a2 2 0 0 1 2 2v11 M5 7h10a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2Z",
        chat: "M21 11.5a8.4 8.4 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.4 8.4 0 0 1-3.8-.9L3 21l1.9-5.7a8.4 8.4 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.4 8.4 0 0 1 3.8-.9h.5a8.5 8.5 0 0 1 8 8z",
        bookmark: "M6 4h12a1 1 0 0 1 1 1v15l-7-4-7 4V5a1 1 0 0 1 1-1Z",
        pin: "M16 9V4l1-1H7l1 1v5c0 3-3 3-3 5v1h14v-1c0-2-3-2-3-5 M12 15v6",
        more: "M4 12h.2 M12 12h.2 M20 12h.2",
        back: "M19 12H5 M12 19l-7-7 7-7",
        attach: "m21.4 11.6-8.8 8.8a5 5 0 0 1-7.1-7.1l9.9-9.9a3 3 0 0 1 4.2 4.2l-9.9 9.9a1 1 0 0 1-1.4-1.4l9.2-9.2",
        image: "M5 3h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2Z M3 16l5-5 5 5 3-3 5 5 M15 8h.1",
        check: "m4 12 4 4 9-9 M13 16l8-8",
        qr: "M3 3h6v6H3z M15 3h6v6h-6z M3 15h6v6H3z M15 15h2v2h-2z M21 15v6h-6",
        down: "m6 9 6 6 6-6",
        chevron: "m9 18 6-6-6-6",
        account: "M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M12 3a4 4 0 1 1 0 8 4 4 0 0 1 0-8z"
    })

    Shape {
        id: drawing
        anchors.centerIn: parent
        width: 24
        height: 24
        scale: Math.min(glyph.width, glyph.height) / 24
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: glyph.ink
            strokeWidth: glyph.name === "more" ? 2.8 : glyph.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                readonly property real t: Math.max(0, Math.min(1, glyph.progress))
                function mix(from: real, to: real): real { return from + (to - from) * t }
                path: {
                    if (glyph.name === "menu") {
                        return "M" + mix(4, 6) + " 6 L" + mix(20, 18) + " " + mix(6,18)
                             + " M" + mix(4, 6) + " 18 L" + mix(20, 18) + " " + mix(18,6)
                    }
                    if (glyph.name === "send") {
                        return "M" + mix(22,20) + " " + mix(2,7)
                            + " L" + mix(15,9) + " " + mix(22,18)
                            + " L" + mix(11,4) + " " + mix(13,13)
                            + " L" + mix(2,9) + " " + mix(9,18)
                            + " Z M" + mix(22,20) + " " + mix(2,7)
                            + " L" + mix(11,9) + " " + mix(13,18)
                    }
                    if (glyph.name === "search") {
                        return "M" + mix(16, 6) + " " + mix(16, 6)
                            + " C" + mix(10,10) + " " + mix(22,10) + " " + mix(1,14) + " " + mix(13,14)
                            + " " + mix(4,18) + " " + mix(7,18)
                            + " C" + mix(7,17.9) + " " + mix(0,17.9) + " " + mix(22,6.1) + " " + mix(7,6.1)
                            + " " + mix(16,6) + " " + mix(16,6)
                            + " M" + mix(16,6) + " " + mix(16,18) + " L" + mix(21,18) + " " + mix(21,6)
                    }
                    return glyph.paths[glyph.name] ?? ""
                }
            }
        }
        ShapePath {
            strokeColor: Qt.rgba(glyph.ink.r, glyph.ink.g, glyph.ink.b,
                                 glyph.name === "menu" ? 1 - glyph.progress : 0)
            strokeWidth: glyph.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M" + (4 + 8 * glyph.progress) + " 12 H" + (20 - 8 * glyph.progress) }
        }
    }
}
