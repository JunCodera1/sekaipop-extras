import QtQuick

// A sign that lights up, with a number, while projects run. They are looked at only when the card is opened.
Item {
    id: root
    required property var host
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property int running: root.hub?.running ?? 0
    readonly property string word: root.running > 0 ? String(root.running) : ""
    property string tip: root.hub ? root.hub.t("title") + (root.running > 0 ? ": " + root.running + " " + root.hub.t("running").toLowerCase() : "") : ""

    implicitWidth: root.host.bar.vertical ? Math.max(sign.implicitWidth, number.implicitWidth) : sign.implicitWidth + (root.word ? 4 + number.implicitWidth : 0)
    implicitHeight: root.host.bar.vertical ? sign.implicitHeight + (root.word ? number.implicitHeight : 0) : sign.implicitHeight

    Text {
        id: sign
        x: root.host.bar.vertical ? (parent.width - width) / 2 : 0
        text: "code_blocks"
        color: root.word ? root.host.bar.ink : root.host.bar.inkSub
        font { family: root.host.theme.iconFont; pixelSize: 20 }
    }
    Text {
        id: number
        visible: root.word !== ""
        x: root.host.bar.vertical ? (parent.width - width) / 2 : sign.width + 4
        y: root.host.bar.vertical ? sign.height : (parent.height - height) / 2
        text: root.word
        color: root.host.bar.ink
        font { family: root.host.theme.fontFamily; pixelSize: 13; weight: Font.ExtraBold; styleName: root.host.theme.fontStyleBold }
    }
}
