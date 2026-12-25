import QtQuick

// A small sign; it lights up and shows the memory in use when that is about to run out.
Item {
    id: root
    required property var host
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property bool lit: root.hub?.tight ?? false
    readonly property string word: root.lit ? Math.round(root.hub.share * 100) + "%" : ""
    property string tip: root.hub ? root.hub.t("memory") + ": " + Math.round(root.hub.share * 100) + "%" + (root.lit ? ", " + root.hub.t("tight") : "") : ""

    implicitWidth: root.host.bar.vertical ? Math.max(sign.implicitWidth, number.implicitWidth) : sign.implicitWidth + (root.word ? 4 + number.implicitWidth : 0)
    implicitHeight: root.host.bar.vertical ? sign.implicitHeight + (root.word ? number.implicitHeight : 0) : sign.implicitHeight

    Text {
        id: sign
        x: root.host.bar.vertical ? (parent.width - width) / 2 : 0
        text: "health_and_safety"
        color: root.lit ? root.host.bar.ink : root.host.bar.inkSub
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
