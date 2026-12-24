import QtQuick

// A gamepad, with the progress while something downloads.
Item {
    id: root
    required property var host
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property var loading: root.hub?.loading[0] ?? null
    readonly property bool lit: root.hub !== null && (root.hub.playing.length > 0 || root.loading !== null)
    readonly property string word: root.loading && root.loading.all > 0 ? Math.floor(root.hub.share(root.loading) * 100) + "%" : ""
    property string tip: !root.hub ? "" : root.loading ? root.loading.name + ": " + root.hub.status(root.loading) : root.hub.playing.length ? root.hub.playing.map(g => g.name).join(", ") : root.hub.t("title")

    implicitWidth: root.host.bar.vertical ? Math.max(sign.implicitWidth, number.implicitWidth) : sign.implicitWidth + (root.word ? 4 + number.implicitWidth : 0)
    implicitHeight: root.host.bar.vertical ? sign.implicitHeight + (root.word ? number.implicitHeight : 0) : sign.implicitHeight

    Text {
        id: sign
        x: root.host.bar.vertical ? (parent.width - width) / 2 : 0
        text: "sports_esports"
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
