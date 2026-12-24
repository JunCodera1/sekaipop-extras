import QtQuick

// The card under the bar entry: one line per game.
Item {
    id: root
    required property var host
    readonly property var t: root.host.theme
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property bool open: root.host.popup.open
    readonly property color bad: root.t.dark ? "#FF8FAB" : "#C2255C"

    implicitWidth: 430
    implicitHeight: Math.min(list.height + 32, root.host.popup.maxHeight)
    onOpenChanged: if (root.hub) root.hub.reset()

    Connections {
        target: root.hub
        function onDone(verb, id, ok) { if (ok && verb === "play") root.host.popup.close() }
    }
    component Words: Text { textFormat: Text.PlainText; elide: Text.ElideRight; color: root.t.ink; font { family: root.t.fontFamily; pixelSize: 13 } }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        width: word.implicitWidth + 24; height: 30; radius: 15
        color: main ? root.t.accentCyan : area.containsMouse ? root.t.surfaceHover : root.t.surface
        border { width: 2; color: pill.warn ? root.bad : root.t.line }
        Words { id: word; anchors.centerIn: parent; text: pill.label; color: pill.warn ? root.bad : pill.main ? root.t.colBorder : root.t.ink; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    Flickable {
        anchors.fill: parent
        contentHeight: list.height + 32
        clip: true; interactive: contentHeight > height
        Column {
            id: list
            x: 16; y: 16; width: parent.width - 32; spacing: 10
            Words { visible: !root.hub || root.hub.items.length === 0; text: root.hub ? root.hub.t(root.hub.watched ? "none" : "off") : "" }
            Repeater {
                model: root.hub ? root.hub.items.length : 0
                Item {
                    id: row
                    required property int index
                    readonly property var game: root.hub.items[index] ?? { id: "", name: "", cover: "", state: "absent", have: 0, all: 0, seconds: 0, speed: 0, left: 0, drive: "" }
                    readonly property var remark: root.hub.notes[game.id] ?? null
                    readonly property bool sharing: game.state === "downloading" || game.state === "partial" && game.all > 0
                    width: list.width; height: 62
                    GameCover { width: 46; height: 62; radius: 9; game: row.game; family: root.t.fontFamily; opacity: root.hub.usable(row.game) ? 1 : 0.45 }
                    Column {
                        x: 58; width: buttons.x - x - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        Words { width: parent.width; text: row.game.name; font { pixelSize: 15; bold: true } }
                        Words { width: parent.width; text: row.remark?.text ?? root.hub.status(row.game); color: row.remark?.bad || row.game.state === "drive" ? root.bad : root.t.ink }
                        Rectangle {
                            visible: row.sharing; width: parent.width; height: 6; radius: 3; color: root.t.surfaceHover
                            Rectangle { height: 6; radius: 3; color: root.t.accentCyan; width: parent.width * Math.max(0.03, root.hub.share(row.game)) }
                        }
                        Words { visible: !row.sharing && text !== ""; width: parent.width; text: root.hub.detail(row.game); opacity: 0.7; font.pixelSize: 12 }
                    }
                    Row {
                        id: buttons
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 6; opacity: root.hub.busy || !root.hub.usable(row.game) ? 0.5 : 1
                        Pill { visible: row.game.state === "playing"; warn: root.hub.sure === row.game.id; label: root.hub.t(warn ? "sure" : "stop"); onClicked: root.hub.act("stop", row.game) }
                        Pill { main: true; label: root.hub.label(row.game); onClicked: root.hub.act("play", row.game) }
                    }
                }
            }
        }
    }
}
