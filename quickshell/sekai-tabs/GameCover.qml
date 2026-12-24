// A game's picture, or its first letter on a colour of its own.
import QtQuick
import Quickshell.Widgets

ClippingRectangle {
    id: root
    required property var game
    property string family: Qt.application.font.family
    readonly property real hue: { let h = 0; for (const c of game.id) h = (h * 31 + c.charCodeAt(0)) % 360; return h / 360 }
    color: Qt.hsla(hue, 0.45, 0.62, 1)
    Rectangle {
        anchors.fill: parent; visible: picture.status !== Image.Ready
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.hsla(root.hue, 0.65, 0.72, 1) }
            GradientStop { position: 1; color: Qt.hsla((root.hue + 0.12) % 1, 0.5, 0.42, 1) }
        }
        Text { anchors.centerIn: parent; text: root.game.name.charAt(0); color: "white"; opacity: 0.9; font { family: root.family; pixelSize: root.height * 0.42; weight: Font.Black } }
    }
    Image {
        id: picture
        anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; mipmap: true
        source: root.game.cover ? "file://" + root.game.cover.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.height: Math.round(root.height * 1.5)
    }
}
