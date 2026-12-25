// The care panel: tiles on top, open programs on the left, cleaning on the right. Every tile and program opens
// a page of its own (CareBook says what is on it).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color bad: "#C2255C"
    property alias ctl: hub
    property alias pages: book
    property var games: null         // GameState: knows which game was forgotten
    property bool open: false

    function toggle() { if (open) { open = false; return } hub.reset(); hub.measure(); book.forget(); web.forget(); book.go(""); open = true }
    function unseen(p) { return book.unseen(p) }

    CareState { id: hub; looking: root.open }
    NetState { id: web; looking: root.open && book.kind === "network"; playing: (root.games?.items ?? []).some(g => g.state === "playing") }
    CareBook { id: book; hub: root.ctl; games: root.games; net: web }
    GlobalShortcut { appid: "sekai-tabs"; name: "care"; onPressed: root.toggle() }
    IpcHandler {
        target: "care"
        function toggle(): void { root.toggle() }
        function view(page: string): void { if (!root.open) root.toggle(); book.go(page) }       // memory, processor, graphics, battery, network, drive:/
        function page(): string { return book.view + " | " + book.title + " | " + book.facts.map(f => f.name + ": " + f.value).join("; ") + " | " + book.rows.map(r => r.name + " " + r.value).join("; ") }
        function status(): string {
            return "open=" + root.open + " used=" + Math.round(hub.share * 100) + "% tight=" + hub.tight + " | " + hub.programs.map(p => hub.name(p) + ": " + hub.detail(p, root.unseen(p))).join(" | ")
                + " | " + (hub.found?.items ?? []).map(i => (hub.picked[i.id] ? "[x] " : "[ ] ") + i.id + " " + hub.size(i.size) + (i.busy ? " busy" : "")).join(", ")
        }
    }

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        height: 32; width: word.implicitWidth + 26; radius: 16
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: pill.warn ? root.bad : root.navy }
        Words { id: word; anchors.centerIn: parent; text: pill.label; color: pill.warn ? root.bad : root.navy; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Tile: Rectangle {
        id: tile
        property string title
        property string value
        property string note
        property real fill: -1       // 0 to 1, or no bar
        property bool warn: false
        signal clicked()
        height: 96; radius: 18; color: warn ? "#FFF0F3" : over.containsMouse ? "#EAFBFA" : "white"
        border { width: 2; color: warn ? root.bad : over.containsMouse ? root.navy : "#C9CBE0" }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
        Words { anchors { right: parent.right; rightMargin: 12 } y: 7; text: "›"; opacity: 0.6; font { pixelSize: 17; bold: true } }
        Words { x: 14; y: 10; width: parent.width - 28; text: tile.title; opacity: 0.75; font.pixelSize: 12 }
        Words { x: 14; y: 27; width: parent.width - 28; text: tile.value; font { pixelSize: 21; bold: true } }
        Words { x: 14; y: 56; width: parent.width - 28; text: tile.note; color: tile.warn ? root.bad : root.navy; font { pixelSize: 12; bold: tile.warn } }
        Rectangle {
            visible: tile.fill >= 0; x: 14; y: 77; width: parent.width - 28; height: 8; radius: 4; color: "#E4E6F5"
            Rectangle { height: 8; radius: 4; color: tile.warn ? root.bad : root.teal; width: parent.width * Math.max(0.03, Math.min(1, tile.fill)) }
        }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekai-care"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            visible: !root.pages.asking       // the password dialog needs the keyboard

            Item {
                id: page
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: if (!book.back()) root.open = false
                NumberAnimation on opacity { from: 0; to: 1; duration: 120 }
                Rectangle { anchors.fill: parent; color: "#66201f35" }
                MouseArea { anchors.fill: parent; onClicked: root.open = false }

                Rectangle {
                    id: card
                    anchors.centerIn: parent
                    width: Math.min(980, page.width - 40); height: Math.min(page.height - 40, 44 + (book.view ? detail.height : col.height))
                    radius: 30; color: "#F4FBFF"; border { width: 4; color: root.navy }
                    NumberAnimation on scale { from: 0.95; to: 1; duration: 160; easing.type: Easing.OutBack }
                    MouseArea { anchors.fill: parent }
                    CareDetail { id: detail; visible: root.pages.view !== ""; x: 24; y: 22; width: parent.width - 48; limit: page.height - 84; hub: root.ctl; book: root.pages; onLeave: root.open = false }
                    Column {
                        id: col
                        visible: book.view === ""
                        x: 24; y: 22; width: parent.width - 48; spacing: 16
                        Rectangle {
                            width: heading.implicitWidth + 40; height: 36; radius: 18; color: root.teal; border { width: 3; color: root.navy }
                            Words { id: heading; anchors.centerIn: parent; text: hub.t("title"); font { pixelSize: 17; bold: true } }
                        }
                        Flow {
                            id: tiles
                            width: parent.width; spacing: 12
                            readonly property int count: book.tiles.length
                            readonly property int first: count > 5 ? Math.ceil(count / 2) : count       // two full rows from six on
                            Repeater {
                                model: tiles.count
                                Tile {
                                    required property int index
                                    readonly property var item: book.tiles[index] ?? { to: "", title: "", value: "", note: "", fill: -1, warn: false }
                                    readonly property int row: index < tiles.first ? tiles.first : tiles.count - tiles.first
                                    width: Math.floor((tiles.width - tiles.spacing * (row - 1)) / row)
                                    title: item.title; value: item.value; note: item.note; fill: item.fill; warn: item.warn; opacity: item.dim ? 0.6 : 1
                                    onClicked: book.go(item.to)
                                }
                            }
                        }
                        Row {
                            width: parent.width; spacing: 16
                            Column {        // ---- programs
                                id: programs
                                width: (parent.width - 16) * 0.58; spacing: 8
                                Words { text: hub.t("programs"); font { pixelSize: 15; bold: true } }
                                Repeater {
                                    model: Math.min(hub.programs.length, 7)
                                    Rectangle {
                                        id: row
                                        required property int index
                                        readonly property var item: hub.programs[index] ?? { id: "", name: "", class: "", game: "", size: 0, swapped: 0, cpu: 0, windows: 0, me: false }
                                        readonly property var remark: hub.notes[item.id] ?? null
                                        readonly property int unseen: root.unseen(item)
                                        width: programs.width; height: 58; radius: 16; color: "white"; border { width: 2; color: unseen >= 3600 ? root.bad : inside.containsMouse ? root.navy : "#C9CBE0" }
                                        MouseArea { id: inside; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: book.go("program:" + row.item.id) }
                                        Image { id: sign; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; sourceSize: Qt.size(64, 64); source: hub.icon(row.item); asynchronous: true }
                                        Column {
                                            x: 56; width: end.x - x - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                                            Words { width: parent.width; text: hub.name(row.item) + "  ›"; font { pixelSize: 15; bold: true } }
                                            Words { width: parent.width; text: row.remark?.text ?? hub.detail(row.item, row.unseen); color: row.remark?.bad || row.unseen >= 3600 ? root.bad : root.navy; font.pixelSize: 12 }
                                        }
                                        Pill {
                                            id: end
                                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                            warn: hub.sure === row.item.id || hub.stubborn === row.item.id; label: hub.label(row.item); opacity: hub.busy ? 0.5 : 1
                                            onClicked: hub.close(row.item)
                                        }
                                    }
                                }
                                Words { visible: hub.now !== null; width: parent.width; opacity: 0.7; font.pixelSize: 12; text: hub.t("rest", hub.size(hub.now?.rest ?? 0)) + ((hub.now?.memory.swapped ?? 0) > 1e9 ? " · " + hub.t("swapped", hub.size(hub.now.memory.swapped)) : "") }
                            }
                            Column {        // ---- cleaning
                                id: cleaning
                                width: parent.width - programs.width - 16; spacing: 8
                                Words { text: hub.t("clean"); font { pixelSize: 15; bold: true } }
                                Words { visible: text !== ""; text: !hub.found ? hub.t("scanning") : hub.found.items.length === 0 ? hub.t("tidy") : "" }
                                Repeater {
                                    model: hub.found?.items.length ?? 0
                                    Rectangle {
                                        id: line
                                        required property int index
                                        readonly property var item: hub.found?.items[index] ?? { id: "again", size: 0, busy: false }
                                        readonly property bool on: !item.busy && (hub.picked[item.id] ?? false)
                                        width: cleaning.width; height: 46; radius: 14; color: on ? "#D6FFFB" : "white"; opacity: item.busy ? 0.6 : 1
                                        border { width: 2; color: on ? root.teal : "#C9CBE0" }
                                        Rectangle {
                                            x: 12; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 6; color: line.on ? root.teal : "white"; border { width: 2; color: root.navy }
                                            Words { visible: line.on; anchors.centerIn: parent; text: "✓"; font { pixelSize: 14; bold: true } }
                                        }
                                        Column {
                                            x: 42; width: amount.x - x - 8; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                                            Words { width: parent.width; text: hub.t(line.item.id); font.bold: true }
                                            Words { width: parent.width; font.pixelSize: 11; opacity: 0.8; text: hub.t(line.item.busy ? "busy" : line.item.id === "trash" ? "trashnote" : line.item.id === "tools" ? "toolsnote" : "again") }
                                        }
                                        Words { id: amount; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: hub.size(line.item.size); font.bold: true }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hub.pick(line.item) }
                                    }
                                }
                                Pill {
                                    visible: (hub.found?.items.length ?? 0) > 0; width: cleaning.width; height: 40; radius: 20
                                    main: true; warn: hub.sure === "clean"; opacity: hub.ticked.length && !hub.busy ? 1 : 0.5
                                    label: warn ? hub.t("suretrash") : hub.busy === "clean" ? hub.t("cleaning") : hub.ticked.length ? hub.t("cleanit", hub.size(hub.tickedSize)) : hub.t("nothing")
                                    onClicked: hub.clean()
                                }
                                Words { visible: text !== "" && hub.busy !== "clean"; width: cleaning.width; wrapMode: Text.Wrap; text: hub.result; color: hub.resultBad ? root.bad : root.navy; font.bold: true }
                                Item {
                                    visible: (hub.found?.downloads.old ?? 0) > 50e6; width: cleaning.width; height: 44
                                    Column {
                                        width: folder.x - 8; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                        Words { width: parent.width; text: hub.t("downloads", hub.size(hub.found?.downloads.size ?? 0)); font.bold: true }
                                        Words { width: parent.width; text: hub.t("old", hub.size(hub.found?.downloads.old ?? 0)); opacity: 0.8; font.pixelSize: 11 }
                                    }
                                    Pill { id: folder; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: hub.t("show"); onClicked: { Quickshell.execDetached(["xdg-open", hub.found.downloads.path]); root.open = false } }
                                }
                            }
                        }
                        Words { anchors.horizontalCenter: parent.horizontalCenter; text: hub.t("hint"); opacity: 0.65; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
