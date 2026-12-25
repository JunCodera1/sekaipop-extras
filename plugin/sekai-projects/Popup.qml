import QtQuick
import Quickshell

// The card under the bar entry: the projects worked on last, and the way to the whole board.
Item {
    id: root
    required property var host
    readonly property var t: root.host.theme
    readonly property var hub: root.host.service ? root.host.service.state : null
    readonly property bool open: root.host.popup.open
    readonly property color bad: root.t.dark ? "#FF8FAB" : "#C2255C"

    implicitWidth: 430
    implicitHeight: Math.min(list.height + 32, root.host.popup.maxHeight)
    onOpenChanged: if (root.hub) { root.hub.reset(); root.hub.watching = root.open; if (root.open) root.hub.look() }
    Component.onDestruction: if (root.hub) root.hub.watching = false

    Connections {
        target: root.hub
        function onDone(tool, ok) { if (ok && !root.hub.staying.includes(tool)) root.host.popup.close() }
    }
    component Words: Text { textFormat: Text.PlainText; elide: Text.ElideRight; color: root.t.ink; font { family: root.t.fontFamily; pixelSize: 13 } }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        width: word.implicitWidth + 24; height: 30; radius: 15
        color: main ? root.t.accentCyan : area.containsMouse ? root.t.surfaceHover : root.t.surface
        border { width: 2; color: root.t.line }
        Words { id: word; anchors.centerIn: parent; text: pill.label; color: pill.main ? root.t.colBorder : root.t.ink; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    Flickable {
        anchors.fill: parent
        contentHeight: list.height + 32
        clip: true; interactive: contentHeight > height
        Column {
            id: list
            x: 16; y: 16; width: parent.width - 32; spacing: 10
            Words { visible: !root.hub || root.hub.shown.length === 0; text: !root.hub ? "" : root.hub.t(root.hub.failed ? "broke" : root.hub.ready ? "none" : "looking") }
            Repeater {
                model: root.hub ? Math.min(root.hub.shown.length, 6) : 0
                Item {
                    id: row
                    required property int index
                    readonly property var item: root.hub.shown[index] ?? { path: "", name: "", ok: true, remote: true, unpushed: 0, stash: 0, empty: false, trees: [], with: "", kind: "" }
                    readonly property int risk: root.hub.risk(item)
                    readonly property var live: root.hub.runNow(item)
                    readonly property bool said: root.hub.note !== "" && root.hub.noteFor === item.path
                    width: list.width; height: 42
                    Rectangle { x: 2; width: 10; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: row.risk === 2 ? "#FF5C8A" : row.risk === 1 ? "#FFC145" : root.t.accentCyan }
                    Column {
                        x: 24; width: end.x - x - 10 - (row.live ? 74 : 0); anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Words { width: parent.width; text: row.item.name; font { pixelSize: 14; bold: true } }
                        Words { width: parent.width; text: row.said ? root.hub.note : row.live ? root.hub.runWords(row.live) : root.hub.status(row.item); color: row.said && !root.hub.busy ? root.bad : root.t.ink; font.pixelSize: 12 }
                    }
                    Pill {
                        visible: row.live !== null; anchors { right: end.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        label: root.hub.t("stop"); opacity: root.hub.busy ? 0.5 : 1; onClicked: root.hub.stop(row.live)
                    }
                    Pill {
                        id: end
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        label: root.hub.editor(row.item)?.name ?? root.hub.t("folder"); opacity: root.hub.busy ? 0.5 : 1
                        onClicked: root.hub.open(row.item, root.hub.editor(row.item)?.id ?? "folder")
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
