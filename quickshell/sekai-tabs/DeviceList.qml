// One card per device, drawn from a DeviceState. Used by the panel and by the bar entry's card.
import QtQuick

Column {
    id: root
    required property var ctl        // DeviceState
    property var shown: ctl.items
    property bool sayNone: true
    property color ink: "#4B4A6E"
    property color line: "#4B4A6E"
    property color cardLine: "#C9CBE0"
    property color surface: "white"
    property color hover: "#E4E6F5"
    property color accent: "#00EFDD"
    property color accentInk: "#4B4A6E"
    property color bad: "#C2255C"
    property string family: Qt.application.font.family
    spacing: 12

    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        width: word.implicitWidth + 28; height: 32; radius: 16
        opacity: root.ctl.busy ? 0.5 : 1
        color: main ? (area.containsMouse ? Qt.lighter(root.accent, 1.15) : root.accent) : (area.containsMouse ? root.hover : root.surface)
        border { width: 2; color: root.line }
        Text { id: word; anchors.centerIn: parent; text: pill.label; textFormat: Text.PlainText; font { family: root.family; pixelSize: 13; bold: true } color: pill.main ? root.accentInk : root.ink }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: !root.ctl.busy; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Words: Text {
        textFormat: Text.PlainText                           // names come from the device: never treat them as markup
        color: root.ink; font.pixelSize: 13; font.family: root.family; elide: Text.ElideRight
    }

    Rectangle {
        visible: root.ctl.message !== null
        width: parent.width; height: said.height + 22; radius: 16; color: root.ctl.message?.bad ? "#FFE1E8" : "#D6FFFB"
        Words { id: said; x: 14; y: 11; width: parent.width - 28; wrapMode: Text.Wrap; elide: Text.ElideNone; color: "#4B4A6E"; text: (root.ctl.message?.bad ? "⚠ " : "✓ ") + (root.ctl.message?.text ?? ""); font { pixelSize: 14; bold: true } }
    }
    Words { visible: root.sayNone && root.shown.length === 0; text: root.ctl.t("none"); font.pixelSize: 14 }
    Repeater {
        model: root.shown
        Rectangle {
            id: card
            required property var modelData
            readonly property var remark: root.ctl.notes[modelData.id] ?? null
            width: root.width; height: inner.height + 24; radius: 18; color: root.surface; border { width: 2; color: root.cardLine }
            Column {
                id: inner
                x: 14; y: 12; width: parent.width - 28; spacing: 9
                Words { width: parent.width; text: root.ctl.title(card.modelData); font { pixelSize: 16; bold: true } }
                Words { visible: card.modelData.kind === "drive" && card.modelData.volumes.length === 0; text: root.ctl.t("blank") }
                Repeater {
                    model: card.modelData.kind === "drive" ? card.modelData.volumes : []
                    Item {
                        id: vol
                        required property var modelData
                        width: inner.width; height: 40
                        readonly property bool known: modelData.free !== null && modelData.free !== undefined
                        Words {
                            y: vol.known ? 2 : 11; width: parent.width - 100
                            text: (card.modelData.volumes.length > 1 && vol.modelData.label ? vol.modelData.label + " · " : "")
                                + (vol.modelData.locked ? root.ctl.t("locked", root.ctl.size(vol.modelData.size)) : vol.known ? root.ctl.t("free", root.ctl.size(vol.modelData.free), root.ctl.size(vol.modelData.size)) : root.ctl.size(vol.modelData.size))
                        }
                        Rectangle {
                            visible: vol.known; y: 26; width: parent.width - 110; height: 8; radius: 4; color: root.hover
                            Rectangle { height: 8; radius: 4; color: root.accent; width: vol.known ? parent.width * Math.max(0.03, Math.min(1, 1 - vol.modelData.free / vol.modelData.size)) : 0 }
                        }
                        Pill { visible: !vol.modelData.locked && !vol.modelData.lost; anchors.right: parent.right; y: 4; main: true; label: root.ctl.t("open"); onClicked: root.ctl.act("open", vol.modelData.id, card.modelData) }
                    }
                }
                Row {
                    spacing: 8; visible: card.modelData.kind === "phone"
                    Pill { main: true; label: root.ctl.t("files"); onClicked: root.ctl.act("files", card.modelData.id, card.modelData) }
                    Pill { label: root.ctl.t("mirror"); onClicked: root.ctl.act("mirror", card.modelData.id, card.modelData) }
                }
                Pill { visible: card.modelData.kind === "drive" && !card.modelData.fixed; label: root.ctl.t("eject"); onClicked: root.ctl.act("eject", card.modelData.id, card.modelData) }
                Words { readonly property bool lost: (card.modelData.volumes ?? []).some(v => v.lost)
                    visible: card.modelData.fixed === true; width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone; text: root.ctl.t(lost ? "lost" : "isfixed"); opacity: 0.7 }
                Words { visible: card.remark !== null; width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone; text: card.remark?.text ?? ""; color: card.remark?.bad ? root.bad : root.ink; font.bold: true }
            }
        }
    }
}
