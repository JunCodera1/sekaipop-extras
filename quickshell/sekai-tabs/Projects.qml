// The project board: every project on the left, the chosen one on the right with what is not saved yet and the
// ways to open it. Uses ProjectState.qml.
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
    readonly property color line: "#C9CBE0"
    property alias ctl: hub
    property bool open: false
    property bool more: false        // the hidden ones too
    property string word: ""         // in the search field
    property string typed: ""        // the same, with letters an input method is still putting together
    property string chosen: ""       // by path, so a new order never moves the choice
    readonly property var list: (more ? hub.items : hub.shown).filter(hub.find(typed))
    readonly property int index: Math.max(0, list.findIndex(p => p.path === chosen))
    readonly property var project: list[index] ?? null

    function toggle() { if (open) { open = false; return } hub.reset(); word = ""; typed = ""; more = false; chosen = hub.shown[0]?.path ?? ""; hub.look(); open = true }
    function move(d) { if (list.length) chosen = list[Math.max(0, Math.min(list.length - 1, index + d))].path }

    ProjectState { id: hub; onDone: (tool, ok) => { if (ok && tool !== "hide") root.open = false } }
    GlobalShortcut { appid: "sekai-tabs"; name: "projects"; onPressed: root.toggle() }
    IpcHandler {
        target: "projects"
        function toggle(): void { root.toggle() }
        function find(text: string): void { if (!root.open) root.toggle(); root.word = text }
        function choose(path: string): void { root.chosen = path }
        function status(): string { return "open=" + root.open + " chosen=" + (root.project?.short ?? "") + " | " + root.list.map(p => p.short + ": " + hub.status(p)).join(" | ") }
    }

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        height: 34; width: name.implicitWidth + 28; radius: 17
        color: main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: root.navy }
        Words { id: name; anchors.centerIn: parent; text: pill.label; font { pixelSize: 14; bold: true } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Dot: Rectangle {
        property int risk: 0
        width: 12; height: 12; radius: 6; color: risk === 2 ? "#FF5C8A" : risk === 1 ? "#FFC145" : root.teal; border { width: 2; color: root.navy }
    }
    // a heading with lines under it, and how many did not fit
    component Section: Column {
        id: section
        property string title
        property int total: 0
        property var rows: []        // { text, note }
        visible: total > 0; spacing: 4
        Words { text: section.title + "  " + section.total; font { pixelSize: 14; bold: true } }
        Repeater {
            model: section.rows.length
            Item {
                id: entry
                required property int index
                readonly property var row: section.rows[index] ?? { text: "", note: "" }
                width: section.width; height: 19
                Words { width: parent.width - (tail.text ? tail.width + 12 : 0); text: "•  " + entry.row.text }
                Words { id: tail; anchors.right: parent.right; width: Math.min(implicitWidth, 200); text: entry.row.note; opacity: 0.65; font.pixelSize: 12 }
            }
        }
        Words { visible: section.total > section.rows.length; text: "    " + hub.t("others", section.total - section.rows.length); opacity: 0.65; font.pixelSize: 12 }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekai-projects"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Item {
                id: page
                anchors.fill: parent
                NumberAnimation on opacity { from: 0; to: 1; duration: 120 }
                Rectangle { anchors.fill: parent; color: "#66201f35" }
                MouseArea { anchors.fill: parent; onClicked: root.open = false }

                Rectangle {
                    id: board
                    anchors.centerIn: parent
                    width: Math.min(1080, page.width - 60); height: Math.min(700, page.height - 80)
                    radius: 30; color: "#F4FBFF"; border { width: 4; color: root.navy }
                    NumberAnimation on scale { from: 0.95; to: 1; duration: 160; easing.type: Easing.OutBack }
                    MouseArea { anchors.fill: parent }

                    Item {
                        id: head
                        x: 24; y: 22; width: parent.width - 48; height: 36
                        Rectangle {
                            id: badge
                            width: heading.implicitWidth + 40; height: 36; radius: 18; color: root.teal; border { width: 3; color: root.navy }
                            Text { id: heading; anchors.centerIn: parent; text: hub.t("title"); color: root.navy; font { pixelSize: 17; bold: true } }
                        }
                        Words { anchors { left: badge.right; leftMargin: 14; verticalCenter: parent.verticalCenter } visible: hub.looking; text: hub.t("looking"); opacity: 0.65 }
                        Pill {
                            anchors { right: field.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            visible: hub.hidden.length > 0; main: root.more; label: hub.t("hiddens", hub.hidden.length); onClicked: root.more = !root.more
                        }
                        Rectangle {
                            id: field
                            anchors.right: parent.right
                            width: 280; height: 36; radius: 18; color: "white"; border { width: 2; color: root.navy }
                            Words { x: 16; anchors.verticalCenter: parent.verticalCenter; visible: input.displayText === ""; text: hub.t("search"); opacity: 0.55; font.pixelSize: 14 }
                            TextInput {
                                id: input
                                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                                focus: true; clip: true; verticalAlignment: TextInput.AlignVCenter; color: root.navy; selectionColor: root.teal; selectedTextColor: root.navy; font.pixelSize: 14
                                text: root.word
                                onTextEdited: root.word = text
                                onDisplayTextChanged: { if (root.typed !== displayText) { root.typed = displayText; root.chosen = "" } }
                                Keys.onPressed: e => {
                                    e.accepted = true
                                    if (e.key === Qt.Key_Escape) { if (text) root.word = ""; else root.open = false }
                                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!e.isAutoRepeat && root.project) hub.open(root.project, "") }
                                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) root.move(1)
                                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.move(-1)
                                    else if (e.key === Qt.Key_PageDown) root.move(8)
                                    else if (e.key === Qt.Key_PageUp) root.move(-8)
                                    else e.accepted = false
                                }
                            }
                        }
                    }

                    ListView {
                        id: rows
                        x: 24; anchors { top: head.bottom; topMargin: 16; bottom: foot.top; bottomMargin: 10 }
                        width: 400; spacing: 8; clip: true; boundsBehavior: Flickable.StopAtBounds
                        model: root.list.length
                        currentIndex: root.index; highlightMoveDuration: 120
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        delegate: Rectangle {
                            id: card
                            required property int index
                            readonly property var item: root.list[index] ?? null
                            readonly property bool sel: item !== null && item.path === root.project?.path
                            width: rows.width; height: 62; radius: 16
                            color: sel ? "#D6FFFB" : over.containsMouse ? "#EAFBFA" : "white"; opacity: item?.hidden ? 0.55 : 1
                            border { width: sel ? 3 : 2; color: sel ? root.teal : root.line }
                            MouseArea {
                                id: over
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: root.chosen = card.item.path
                                onDoubleClicked: hub.open(card.item, "")
                            }
                            Dot { x: 16; anchors.verticalCenter: parent.verticalCenter; risk: card.item ? hub.risk(card.item) : 0 }
                            Words { id: when; anchors { right: parent.right; rightMargin: 14 } y: 11; text: card.item?.time ? hub.ago(card.item.time) : ""; opacity: 0.65; font.pixelSize: 12 }
                            Words { x: 42; y: 9; width: when.x - x - 10; text: card.item?.name ?? ""; font { pixelSize: 15; bold: true } }
                            Words { x: 42; y: 33; width: parent.width - x - 14; text: card.item ? hub.status(card.item) : ""; opacity: 0.85 }
                        }
                    }
                    Words {
                        anchors.centerIn: rows; visible: root.list.length === 0; opacity: 0.7; font.pixelSize: 15
                        text: hub.t(hub.items.length && root.typed ? "nomatch" : hub.failed ? "broke" : hub.ready ? "none" : "looking")
                    }

                    Rectangle {
                        anchors { left: rows.right; leftMargin: 16; right: parent.right; rightMargin: 24; top: rows.top; bottom: rows.bottom }
                        visible: root.project !== null
                        radius: 20; color: "white"; border { width: 2; color: root.line }
                        Flickable {
                            id: sheet
                            readonly property var p: root.project ?? { path: "", short: "", name: "", kind: "", ok: true, remote: true, site: "", unpushed: 0, commits: [], stash: 0, fetched: 0, empty: false, last: "", trees: [], hidden: false, with: "" }
                            readonly property var first: hub.editor(p)
                            anchors { fill: parent; margins: 18 }
                            contentHeight: about.height; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
                            onPChanged: contentY = 0
                            Column {
                                id: about
                                width: sheet.width; spacing: 14
                                Item {
                                    width: parent.width; height: 48
                                    Words { width: parent.width - (tag.visible ? tag.width + 12 : 0); text: sheet.p.name; font { pixelSize: 21; bold: true } }
                                    Words { y: 29; width: parent.width; text: sheet.p.short; opacity: 0.65 }
                                    Rectangle {
                                        id: tag
                                        visible: sheet.p.kind !== ""; anchors.right: parent.right; y: 2; width: sort.implicitWidth + 20; height: 24; radius: 12; color: "#E4E6F5"
                                        Words { id: sort; anchors.centerIn: parent; text: sheet.p.kind; font { pixelSize: 12; bold: true } }
                                    }
                                }
                                Flow {
                                    width: parent.width; spacing: 8; opacity: hub.busy ? 0.5 : 1
                                    Repeater {
                                        model: hub.editors
                                        Pill { required property var modelData; main: modelData.id === sheet.first?.id; label: modelData.name; onClicked: hub.open(sheet.p, modelData.id) }
                                    }
                                    Pill { visible: hub.terminal; label: hub.t("shell"); onClicked: hub.open(sheet.p, "terminal") }
                                    Pill { label: hub.t("folder"); onClicked: hub.open(sheet.p, "folder") }
                                    Pill { visible: sheet.p.site !== ""; label: (sheet.p.site === "github.com" ? "GitHub" : sheet.p.site) + " ↗"; onClicked: hub.open(sheet.p, "web") }
                                }
                                Words { visible: hub.note !== "" && hub.noteFor === sheet.p.path; text: hub.note; color: hub.busy ? root.navy : root.bad; font.bold: true }

                                Rectangle {
                                    visible: sheet.p.ok && !sheet.p.remote
                                    width: parent.width; height: warning.height + 20; radius: 12; color: "#FFF0F3"; border { width: 2; color: root.bad }
                                    Words { id: warning; x: 14; y: 10; width: parent.width - 28; wrapMode: Text.WordWrap; elide: Text.ElideNone; text: hub.t("nowhere"); color: root.bad; font.bold: true }
                                }
                                Words { visible: !sheet.p.ok; text: hub.t("unread"); color: root.bad; font.bold: true }

                                Column {
                                    visible: sheet.p.trees.length > 0; width: parent.width; spacing: 6
                                    Words { visible: sheet.p.trees.length > 1; text: hub.t("folders") + "  " + sheet.p.trees.length; font { pixelSize: 14; bold: true } }
                                    Repeater {
                                        model: sheet.p.trees.length
                                        Rectangle {
                                            id: tree
                                            required property int index
                                            readonly property var item: sheet.p.trees[index] ?? { path: "", branch: "", changed: 0, behind: 0 }
                                            readonly property bool many: sheet.p.trees.length > 1
                                            width: about.width; height: many ? 48 : 20; radius: 12; color: many ? "#F4FBFF" : "transparent"
                                            Column {
                                                x: tree.many ? 12 : 0; anchors.verticalCenter: parent.verticalCenter; width: (go.visible ? go.x : parent.width) - x - 10
                                                Words { visible: tree.many; width: parent.width; text: tree.item.path.split("/").pop(); font.bold: true }
                                                Words {
                                                    width: parent.width; opacity: 0.8; font.pixelSize: tree.many ? 12 : 13
                                                    text: [hub.branch(tree.item), tree.many && tree.item.changed ? hub.t("changed", tree.item.changed) : "", tree.item.behind ? hub.t("behind", tree.item.behind) : "", tree.item.gone ? hub.t("unread") : ""].filter(s => s).join(" · ")
                                                }
                                            }
                                            Pill {
                                                id: go
                                                visible: tree.many && sheet.first !== null; height: 28; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                                label: sheet.first?.name ?? ""; onClicked: hub.open(sheet.p, sheet.first.id, tree.item.path)
                                            }
                                        }
                                    }
                                }
                                Section {
                                    width: parent.width; title: hub.t("files"); total: hub.changed(sheet.p)
                                    rows: sheet.p.trees.reduce((a, x) => a.concat(x.files.map(f => ({ text: f, note: sheet.p.trees.length > 1 ? x.path.split("/").pop() : "" }))), []).slice(0, 10)
                                }
                                Section {
                                    width: parent.width; title: hub.t("commits"); total: sheet.p.unpushed
                                    rows: sheet.p.commits.slice(0, 10).map(c => ({ text: c.text, note: c.branch }))
                                }
                                Words { visible: sheet.p.stash > 0; text: hub.t("stash", sheet.p.stash); font.bold: true }
                                Words { visible: sheet.p.ok && sheet.p.remote && hub.risk(sheet.p) === 0; text: "✓  " + hub.t("nothing"); font.bold: true }
                                Words { visible: sheet.p.last !== ""; width: parent.width; text: hub.t("last", sheet.p.last); opacity: 0.75 }
                                Words { visible: sheet.p.ok && sheet.p.remote; width: parent.width; text: sheet.p.fetched ? hub.t("asof", hub.ago(sheet.p.fetched)) : hub.t("never"); opacity: 0.65; font.pixelSize: 12 }
                                Pill { height: 28; label: hub.t(sheet.p.hidden ? "unhide" : "hide"); opacity: 0.8; onClicked: hub.hide(sheet.p, !sheet.p.hidden) }
                            }
                        }
                    }
                    Words { id: foot; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } text: hub.t("hint"); opacity: 0.65; font.pixelSize: 12 }
                }
            }
        }
    }
}
