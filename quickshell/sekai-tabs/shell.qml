//@ pragma UseQApplication
// Window list for Alt+Tab and the top-left corner. Started by sekai-tabs-run.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

ShellRoot {
    id: root
    readonly property int appCount: DesktopEntries.applications.values.length   // load the app list early
    property bool open: false        // choosing
    property bool sticky: false      // opened from the corner: stays until a click or Esc
    property bool shown: false       // drawn (a quick Alt+Tab tap never draws it)
    property var wins: []
    property int index: 0
    property int pending: 0          // Tab presses that came before the list was ready
    property bool ready: false
    property var hoverFrom: null     // where the pointer was when the list appeared
    property bool commitWhenReady: false

    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"

    function start(step, stick) {
        if (open) { if (!stick) move(step); return }
        open = true; hoverFrom = null; sticky = stick; ready = false; commitWhenReady = false; pending = step; index = 0
        list.running = true
        if (stick) shown = true; else showLater.restart()
    }
    function move(d) {
        if (!ready) { pending += d; return }
        if (wins.length) index = ((index + d) % wins.length + wins.length) % wins.length
    }
    function close() { open = false; shown = false; ready = false; showLater.stop() }
    function commit() {
        if (!open) return
        if (!ready) { commitWhenReady = true; return }
        const w = wins[index]; close()
        if (w) Quickshell.execDetached(["hyprctl", "--batch", "dispatch hl.dsp.focus({ window = \"address:" + w.address + "\" })"
            + (w.floating ? " ; dispatch hl.dsp.window.bring_to_top()" : "")])
    }
    function released() { if (open && !sticky) commit() }

    Devices { id: gadgets; quiet: rescue.visible; onPanelChanged: if (panel && rescue.drive) rescue.shown = true }
    Rescue { id: rescue; ctl: gadgets.ctl; friend: chibi; beside: gadgets.panel }
    Games { id: gameHub }
    Care { id: care; games: gameHub.ctl }
    Projects { id: projects }
    Chibi { id: chibi; games: gameHub.ctl; care: care.ctl; projects: projects.ctl }
    Projector { id: projector; friend: chibi; onTool: name => stage.use(name) }
    Stage { id: stage; vi: projector.vi; plugged: projector.on }
    GameGuard { games: gameHub.ctl; care: care.ctl; friend: chibi }

    Timer { id: showLater; interval: 130; onTriggered: if (root.open) root.shown = true }

    Process {
        id: list
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let a = []
                try { a = JSON.parse(text) } catch (e) {}
                a = a.filter(w => w.mapped && !w.hidden && w.title !== "" && w.workspace.id > 0)
                a.sort((x, y) => x.focusHistoryID - y.focusHistoryID)
                root.wins = a; root.ready = true
                const p = root.pending; root.pending = 0
                root.move(p)
                if (a.length === 0) root.close()
                else if (root.commitWhenReady) root.commit()
            }
        }
    }

    GlobalShortcut { appid: "sekai-tabs"; name: "next"; onPressed: root.start(1, false) }
    GlobalShortcut { appid: "sekai-tabs"; name: "prev"; onPressed: root.start(-1, false) }
    GlobalShortcut { appid: "sekai-tabs"; name: "commit"; onPressed: root.released() }
    IpcHandler {
        target: "tabs"
        function toggle(): void { if (root.open) root.close(); else root.start(0, true) }
        function open(): void { if (!root.open) root.start(0, true) }
        function close(): void { root.close() }
        function next(): void { root.start(1, false) }
        function commit(): void { root.released() }
        function status(): string { return "open=" + root.open + " shown=" + root.shown + " index=" + root.index + " " + root.wins.map(w => w.title.slice(0, 16)).join(" | ") }
    }

    // Top-left corner: rest the pointer there for a moment.
    PanelWindow {
        anchors { top: true; left: true }
        implicitWidth: 6; implicitHeight: 6
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "sekai-tabs-corner"
        visible: !(ToplevelManager.activeToplevel?.fullscreen ?? false)
        MouseArea {
            anchors.fill: parent; hoverEnabled: true
            onEntered: dwell.restart()
            onExited: dwell.stop()
        }
        Timer { id: dwell; interval: 150; onTriggered: if (!root.open) root.start(0, true) }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekai-tabs"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Item {
                anchors.fill: parent
                focus: true
                opacity: root.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 110 } }
                Keys.onPressed: e => {
                    e.accepted = true
                    if (e.key === Qt.Key_Escape) root.close()
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.commit()
                    else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) root.move(-1)
                    else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) root.move(1)
                    else if (e.key === Qt.Key_Down) root.move(grid.columns)
                    else if (e.key === Qt.Key_Up) root.move(-grid.columns)
                }
                Keys.onReleased: e => { if (e.key === Qt.Key_Alt || e.key === Qt.Key_Meta) root.released() }

                Rectangle { anchors.fill: parent; color: "#66201f35" }
                MouseArea { anchors.fill: parent; onClicked: root.close() }

                Rectangle {
                    anchors.centerIn: parent
                    width: grid.width + 48; height: col.height + 40
                    radius: 30; color: "#F4FBFF"; border { width: 4; color: root.navy }
                    scale: root.shown ? 1 : 0.95
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                    MouseArea { anchors.fill: parent }
                    Column {
                        id: col
                        anchors.centerIn: parent
                        spacing: 14
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(grid.width, head.implicitWidth + 40); height: 36; radius: 18
                            color: root.teal; border { width: 3; color: root.navy }
                            Text {
                                id: head
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, grid.width - 40)
                                text: root.wins[root.index]?.title ?? "Open windows"
                                elide: Text.ElideRight; textFormat: Text.PlainText
                                font { pixelSize: 16; bold: true } color: root.navy
                            }
                        }
                        Grid {
                            id: grid
                            readonly property int cardW: root.wins.length <= 4 ? 300 : 250
                            columns: Math.max(1, Math.min(root.wins.length, root.wins.length <= 8 ? 4 : 6))
                            spacing: 14
                            Repeater {
                                model: root.wins
                                Rectangle {
                                    id: card
                                    required property var modelData
                                    required property int index
                                    readonly property bool sel: index === root.index
                                    readonly property var handle: Hyprland.toplevels.values.find(t => "0x" + t.address === modelData.address)?.wayland ?? null
                                    readonly property var entry: {
                                        DesktopEntries.applications.values.length   // look again once the app list has loaded
                                        return DesktopEntries.byId(modelData.class) ?? DesktopEntries.heuristicLookup(modelData.class)
                                    }
                                    width: grid.cardW; height: Math.round(width * 0.62) + 44
                                    radius: 20; color: sel ? "#D6FFFB" : "white"
                                    border { width: sel ? 5 : 2; color: sel ? root.teal : "#C9CBE0" }
                                    ClippingRectangle {
                                        x: 10; y: 10; width: parent.width - 20; height: parent.height - 54
                                        radius: 12; color: "#2b2a3f"
                                        IconImage {
                                            anchors.centerIn: parent; implicitSize: 64
                                            source: Quickshell.iconPath(card.entry?.icon ?? card.modelData.class, "application-x-executable")
                                        }
                                        ScreencopyView {
                                            anchors.centerIn: parent
                                            captureSource: root.shown ? card.handle : null
                                            live: false
                                            constraintSize: Qt.size(parent.width, parent.height)
                                        }
                                    }
                                    Row {
                                        x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 9; spacing: 8
                                        IconImage {
                                            implicitSize: 24
                                            source: Quickshell.iconPath(card.entry?.icon ?? card.modelData.class, "application-x-executable")
                                        }
                                        Text {
                                            width: card.width - 92; elide: Text.ElideRight; textFormat: Text.PlainText
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: card.entry?.name || card.modelData.title
                                            font { pixelSize: 14; bold: card.sel } color: root.navy
                                        }
                                        Rectangle {
                                            width: 26; height: 24; radius: 12; color: root.navy
                                            Text { anchors.centerIn: parent; text: card.modelData.workspace.id; color: "white"; font { pixelSize: 13; bold: true } }
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; hoverEnabled: true
                                        onPositionChanged: m => {
                                            // only a pointer that really moves may choose, not one already resting here
                                            const g = mapToItem(null, m.x, m.y)
                                            if (!root.shown) return
                                            if (!root.hoverFrom) { root.hoverFrom = g; return }
                                            if (Math.abs(g.x - root.hoverFrom.x) + Math.abs(g.y - root.hoverFrom.y) > 6) root.index = card.index
                                        }
                                        onClicked: { root.index = card.index; root.commit() }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
