// One picture out of a sheet of 8 across and 11 down, each 192 x 208 (the "Codex pet v2" layout).
import QtQuick

Item {
    id: root
    property url sheet
    property int frame: 6            // counted from the top left, row by row
    property real size: 150          // width
    readonly property bool ready: picture.status === Image.Ready
    width: size; height: Math.round(size * 208 / 192)
    clip: true
    Image {
        id: picture
        source: root.sheet; asynchronous: true; smooth: true; mipmap: true
        width: root.width * 8; height: root.height * 11
        x: -(root.frame % 8) * root.width; y: -Math.floor(root.frame / 8) * root.height
    }
}
