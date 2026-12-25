import QtQuick
import Quickshell

// The card under the bar entry: memory, the biggest programs, and the way to the whole panel.
Item {
    id: root
    required property var host
    readonly property var t: root.host.theme
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property bool open: root.host.popup.open
    readonly property color bad: root.t.dark ? "#FF8FAB" : "#C2255C"

    implicitWidth: 400
    implicitHeight: Math.min(list.height + 32, root.host.popup.maxHeight)
    onOpenChanged: if (root.hub) { root.hub.reset(); root.hub.looking = root.open }
    Component.onDestruction: if (root.hub) root.hub.looking = false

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
            Column {
                width: parent.width; spacing: 6
                Words { text: !root.hub ? "" : root.hub.t("memory") + " " + Math.round(root.hub.share * 100) + "%" + (root.hub.tight ? ", " + root.hub.t("tight") : ""); color: root.hub?.tight ? root.bad : root.t.ink; font { pixelSize: 15; bold: true } }
                Rectangle {
                    width: parent.width; height: 8; radius: 4; color: root.t.surfaceHover
                    Rectangle { height: 8; radius: 4; color: root.hub?.tight ? root.bad : root.t.accentCyan; width: parent.width * Math.max(0.03, root.hub?.share ?? 0) }
                }
            }
            Repeater {
                model: root.hub ? Math.min(root.hub.programs.length, 5) : 0
                Item {
                    id: row
                    required property int index
                    readonly property var item: root.hub.programs[index] ?? { id: "", name: "", class: "", game: "", size: 0, cpu: 0, me: false }
                    readonly property var remark: root.hub.notes[item.id] ?? null
                    width: list.width; height: 42
                    Image { width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter; sourceSize: Qt.size(60, 60); source: root.hub.icon(row.item); asynchronous: true }
                    Column {
                        x: 42; width: end.x - x - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Words { width: parent.width; text: root.hub.name(row.item); font { pixelSize: 14; bold: true } }
                        Words { width: parent.width; text: row.remark?.text ?? root.hub.detail(row.item, 0); color: row.remark?.bad ? root.bad : root.t.ink; font.pixelSize: 12 }
                    }
                    Pill {
                        id: end
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        warn: root.hub.sure === row.item.id || root.hub.stubborn === row.item.id; label: root.hub.label(row.item); opacity: root.hub.busy ? 0.5 : 1
                        onClicked: root.hub.close(row.item)
                    }
                }
            }
            Pill {
                width: list.width; height: 34; radius: 17; main: true; label: root.hub ? root.hub.t("more") : ""
                onClicked: { root.host.popup.close(); Quickshell.execDetached([root.hub.helper, "panel"]) }
            }
        }
    }
}
