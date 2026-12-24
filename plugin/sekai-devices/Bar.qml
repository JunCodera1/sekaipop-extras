import QtQuick

// A USB sign, with the number of things that can be unplugged.
Item {
    id: root
    required property var host
    readonly property var svc: root.host.service
    readonly property int count: root.svc ? root.svc.loose.length : 0
    property string tip: !root.svc ? "" : root.count ? root.svc.loose.map(d => root.svc.state.title(d)).join(", ") : root.svc.state.t("title")

    implicitWidth: root.host.bar.vertical ? Math.max(sign.implicitWidth, number.implicitWidth) : sign.implicitWidth + (root.count ? 4 + number.implicitWidth : 0)
    implicitHeight: root.host.bar.vertical ? sign.implicitHeight + (root.count ? number.implicitHeight : 0) : sign.implicitHeight

    Text {
        id: sign
        x: root.host.bar.vertical ? (parent.width - width) / 2 : 0
        text: "usb"
        color: root.count ? root.host.bar.ink : root.host.bar.inkSub
        font { family: root.host.theme.iconFont; pixelSize: 20 }
    }
    Text {
        id: number
        visible: root.count > 0
        x: root.host.bar.vertical ? (parent.width - width) / 2 : sign.width + 4
        y: root.host.bar.vertical ? sign.height : (parent.height - height) / 2
        text: root.count
        color: root.host.bar.ink
        font { family: root.host.theme.fontFamily; pixelSize: 13; weight: Font.ExtraBold; styleName: root.host.theme.fontStyleBold }
    }
}
