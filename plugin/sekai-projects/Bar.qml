import QtQuick

// Only a sign: the projects are looked at when the card is opened, not all day long.
Text {
    id: root
    required property var host
    property string tip: root.host.service ? root.host.service.state.t("title") : ""
    text: "code_blocks"
    color: root.host.bar.inkSub
    font { family: root.host.theme.iconFont; pixelSize: 20 }
}
