// Running one working folder of a project: which command, what runs now, what it says. Uses ProjectState.qml.
import QtQuick

Column {
    id: root
    required property var hub        // ProjectState
    required property var project
    required property var tree       // the chosen working folder
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color bad: "#C2255C"
    readonly property string path: tree?.path ?? ""
    readonly property var targets: tree?.runs ?? []
    property string picked: ""
    readonly property var target: targets.find(t => t.id === picked) ?? targets.find(t => t.id === project?.used?.[path] && !t.missing) ?? targets[0] ?? null
    readonly property var live: hub.runs.filter(r => r.tree === path)
    readonly property bool up: live.some(r => r.id === target?.id && (r.state === "running" || r.state === "stopping"))
    property bool editing: false
    signal stay()                    // this folder stays the chosen one, also when nothing runs in it any more
    signal typed()                   // the keyboard can go back to the search field

    function start() { if (target && !up && !target.missing) { stay(); hub.run(project, path, target) } }
    function edit(on) {
        if (on) { const now = targets.find(t => t.own) ?? (target?.name === "install" ? targets.find(t => t.missing) : target); line.text = now?.command ?? ""; windowed.ticked = now?.window ?? false }
        editing = on
        if (on) { line.forceActiveFocus(); line.selectAll() } else typed()
    }
    onPathChanged: { picked = ""; if (editing) edit(false) }
    spacing: 8

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool on: true
        signal clicked()
        height: 30; width: name.implicitWidth + 24; radius: 15; opacity: on ? 1 : 0.45
        color: main ? (area.containsMouse && on ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse && on ? "#E4E6F5" : "white")
        border { width: 2; color: root.navy }
        Words { id: name; anchors.centerIn: parent; text: pill.label; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pill.on) pill.clicked() }
    }

    Item {
        width: parent.width; height: 28
        Words { anchors.verticalCenter: parent.verticalCenter; text: root.hub.t("run"); font { pixelSize: 14; bold: true } }
        Pill { visible: !root.editing; anchors.right: parent.right; height: 28; label: root.hub.t(root.targets.length ? "edit" : "own"); onClicked: root.edit(true) }
    }
    Words { visible: root.targets.length === 0 && !root.editing; text: root.hub.t("norun"); opacity: 0.7 }

    Flow {
        visible: root.targets.length > 1 && !root.editing; width: parent.width; spacing: 6
        Repeater {
            model: root.targets.length
            Rectangle {
                id: choice
                required property int index
                readonly property var item: root.targets[index] ?? { id: "", name: "", own: false }
                readonly property bool sel: item.id === root.target?.id
                width: label.implicitWidth + 22; height: 26; radius: 13; color: sel ? "#D6FFFB" : "white"; border { width: sel ? 2 : 1; color: sel ? root.teal : "#C9CBE0" }
                Words { id: label; anchors.centerIn: parent; text: choice.item.name || root.hub.t("own"); font { pixelSize: 12; bold: choice.sel } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked = choice.item.id }
            }
        }
    }
    Rectangle {
        visible: root.target !== null && !root.editing
        width: parent.width; height: 44; radius: 12; color: "#F4FBFF"; border { width: 1; color: "#C9CBE0" }
        Words {
            x: 14; anchors.verticalCenter: parent.verticalCenter; width: go.x - 26 - (hint.visible ? hint.width + 10 : 0)
            text: "$ " + (root.target?.command ?? ""); font.family: "monospace"
        }
        Words { id: hint; visible: root.target?.window ?? false; anchors { right: go.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.hub.t("inwindow"); opacity: 0.65; font.pixelSize: 12 }
        Pill {
            id: go
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            main: true; height: 30; label: "▶ " + root.hub.t("run"); on: !root.up && !root.hub.busy && !(root.target?.missing ?? true); onClicked: root.start()
        }
    }
    Words { visible: (root.target?.missing ?? false) && !root.editing; text: root.hub.t("missing"); color: root.bad; font.bold: true }

    Rectangle {
        visible: root.editing
        width: parent.width; height: 100; radius: 12; color: "#F4FBFF"; border { width: 2; color: root.teal }
        TextInput {
            id: line
            x: 14; y: 12; width: parent.width - 28; clip: true; color: root.navy; selectionColor: root.teal; selectedTextColor: root.navy; font { family: "monospace"; pixelSize: 14 }
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhPreferLatin
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { e.accepted = true; root.edit(false) }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; if (!e.isAutoRepeat) keep.clicked() }
            }
        }
        Words { x: 14; y: 36; width: parent.width - 28; text: root.hub.t("emptyremoves"); opacity: 0.6; font.pixelSize: 12 }
        Pill { id: windowed; x: 10; y: 60; property bool ticked: false; main: ticked; label: (ticked ? "✓ " : "") + root.hub.t("terminalmode"); onClicked: ticked = !ticked }
        Row {
            anchors { right: parent.right; rightMargin: 10 } y: 60; spacing: 8
            Pill { label: root.hub.t("cancel"); onClicked: root.edit(false) }
            Pill { id: keep; main: true; label: root.hub.t("save"); onClicked: { root.hub.command(root.project, root.path, line.displayText, windowed.ticked); root.picked = ""; root.edit(false) } }
        }
    }

    Repeater {
        model: root.live.length
        Rectangle {
            id: box
            required property int index
            readonly property var run: root.live[index] ?? { id: "", name: "", command: "", state: "done", ports: [], since: 0, memory: 0, clash: null, window: false }
            readonly property bool wrong: run.state === "failed"
            readonly property bool alive: run.state === "running" || run.state === "stopping"
            readonly property bool open: root.hub.logOf === run.id
            width: root.width; height: inside.height + 20; radius: 12; color: wrong ? "#FFF0F3" : alive ? "#E9FFFD" : "#F4FBFF"; border { width: 2; color: wrong ? root.bad : alive ? root.teal : "#C9CBE0" }
            Column {
                id: inside
                x: 12; y: 10; width: parent.width - 24; spacing: 8
                Item {
                    width: parent.width; height: 34
                    Column {
                        anchors.verticalCenter: parent.verticalCenter; width: buttons.x - 10
                        Words { width: parent.width; text: root.hub.runWords(box.run); color: box.wrong ? root.bad : root.navy; font.bold: true }
                        Words { width: parent.width; text: box.run.command; opacity: 0.7; font { family: "monospace"; pixelSize: 12 } }
                    }
                    Row {
                        id: buttons
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
                        Repeater { model: box.run.ports.slice(0, 3); Pill { required property var modelData; required property int index; main: index === 0; label: ":" + modelData + " ↗"; onClicked: root.hub.visit(modelData) } }
                        Pill { visible: !box.run.window; label: root.hub.t("log"); onClicked: root.hub.readLog(box.open ? "" : box.run.id) }
                        Pill { on: !root.hub.busy && box.run.state !== "stopping"; label: root.hub.t(box.alive ? "stop" : "forget"); onClicked: { root.stay(); root.hub.stop(box.run) } }
                    }
                }
                Words { visible: box.run.clash !== null; width: parent.width; text: box.run.clash ? root.hub.clashWords(box.run.clash) : ""; color: root.bad; font.bold: true }
                Rectangle {
                    visible: box.open; width: parent.width; height: 210; radius: 10; color: "#2B2A45"
                    Words { anchors.centerIn: parent; visible: root.hub.spoken.length === 0; text: root.hub.t("silent"); color: "white"; opacity: 0.6 }
                    ListView {
                        id: words
                        property bool follow: true       // until you scroll up
                        anchors { fill: parent; margins: 10 }
                        clip: true; boundsBehavior: Flickable.StopAtBounds; model: box.open ? root.hub.spoken : []
                        onMovementEnded: follow = atYEnd
                        onCountChanged: if (follow) Qt.callLater(positionViewAtEnd)
                        delegate: Words { required property string modelData; width: words.width; text: modelData; wrapMode: Text.WrapAnywhere; elide: Text.ElideNone; color: "#EAF6FF"; font { family: "monospace"; pixelSize: 12 } }
                    }
                }
            }
        }
    }
}
