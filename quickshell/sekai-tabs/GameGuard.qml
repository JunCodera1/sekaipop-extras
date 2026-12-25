// A small card in the corner while a game runs: another game is still open, or memory is running short.
// It asks, and closes nothing by itself. It never takes the keyboard, so the game keeps its keys, and it only
// speaks up when there is something to close.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property var games: null         // GameState
    property var care: null          // CareState
    property var friend: null        // Chibi: the card sits above her, or brings its own picture of her
    readonly property color navy: "#4B4A6E"
    readonly property color teal: "#00EFDD"
    readonly property bool vi: games?.vi ?? false

    property string kind: ""         // second, memory or video; "" shows nothing
    property var culprit: null       // the program to close, as sekai-care describes it
    property string player: ""       // name of the game being played
    property var before: null        // the games that were running at the last look
    property var kept: ({})          // programs you chose to keep, until the last game ends
    property var told: ({})          // kind -> when
    readonly property var remark: culprit ? care?.notes[culprit.id] ?? null : null

    readonly property var words: ({
        second: ["%1 is still open", "%1 vẫn đang mở"], memory: ["Memory is running short", "RAM sắp cạn"], video: ["Video memory is almost full", "Bộ nhớ card sắp đầy"],
        both: ["It holds %1 of memory and %2 of video memory.", "Nó giữ %1 RAM và %2 bộ nhớ card."], one: ["It holds %1 of memory.", "Nó giữ %1 RAM."],
        why: ["Close it so %1 runs smoothly?", "Đóng nó để %1 chạy mượt hơn nha?"], holds: ["%1 holds %2.", "%1 đang giữ %2."], keep: ["Keep it", "Để đó"]
    })
    function t(key, a, b) { return words[key][vi ? 1 : 0].replace("%1", () => a ?? "").replace("%2", () => b ?? "") }
    readonly property string story: {
        if (!culprit || !care) return ""
        if (kind !== "second") return t("holds", care.name(culprit), care.size(kind === "video" ? culprit.video : culprit.size)) + "\n" + t("why", player)
        return (culprit.video >= 1e8 ? t("both", care.size(culprit.size), care.size(culprit.video)) : t("one", care.size(culprit.size))) + "\n" + t("why", player)
    }

    // ---- when to speak
    Connections {
        target: root.games
        function onItemsChanged() {
            const now = {}, list = root.games.playing
            for (const g of list) now[g.id] = true
            const fresh = list.filter(g => root.before && !root.before[g.id]), old = list.filter(g => root.before?.[g.id])
            root.before = now
            if (!list.length) { root.kept = ({}); root.told = ({}); if (root.kind) root.hide() }
            else if (root.games.mode && fresh.length && old.length) root.ask("second", old.sort((a, b) => b.unseen - a.unseen)[0].id, fresh[0])
        }
        function onTightChanged() { root.worry() }
    }
    function worry() {
        const what = games?.tight ?? ""
        if (!what || !games.mode || kind || looker.running || Date.now() - (told[what] ?? 0) < 1800e3) return
        const front = games.playing.slice().sort((a, b) => a.unseen - b.unseen)[0]
        if (front) ask(what, "", front)
    }
    function ask(what, game, front) {
        if (looker.running || !care) return
        looker.what = what; looker.game = game; looker.front = front; looker.running = true
    }
    // Closing a launcher, or Steam, could take the game with it.
    function closable(p, front) { return !p.me && p.game !== front.id && !kept[p.id] && (p.game || !/launcher|^steam$/i.test(p.class)) }
    Process {
        id: looker
        property string what; property string game; property var front
        command: [root.care?.helper ?? "true", "look"]
        stdout: StdioCollector { id: seen }
        onExited: {
            let all = []
            try { all = JSON.parse(seen.text).programs } catch (e) { console.warn("sekai-care:", e) }
            const weight = p => what === "video" ? p.video : p.size, least = what === "video" ? 3e8 : 8e8
            const p = what === "second" ? all.find(p => p.game === game && !root.kept[p.id])
                : all.filter(p => root.closable(p, front) && weight(p) >= least).sort((a, b) => !!b.game - !!a.game || weight(b) - weight(a))[0]
            if (what !== "second") { const n = Object.assign({}, root.told); n[what] = Date.now(); root.told = n }
            if (!p) return
            root.care.vi = root.vi; root.care.note(p.id, ""); root.culprit = p; root.player = front.name; root.kind = what; away.restart()
        }
    }
    function hide() { kind = ""; culprit = null; away.stop(); later.restart() }
    function keep() { const k = Object.assign({}, kept); k[culprit.id] = true; kept = k; hide() }
    function close() { away.restart(); care.close(culprit) }
    Timer { id: away; interval: 30000; onTriggered: root.hide() }
    Timer { id: later; interval: 60000; onTriggered: root.worry() }
    Timer { interval: 3500; running: root.kind !== "" && root.remark !== null && !root.remark.bad && root.care?.busy === ""; onTriggered: root.hide() }

    IpcHandler {
        target: "guard"
        function status(): string { return "kind=" + root.kind + " program=" + (root.culprit ? root.care.name(root.culprit) : "") + " tight=" + (root.games?.tight ?? "") + " mode=" + root.games?.mode + " wallpaper-off=" + root.games?.still }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        width: Math.max(84, text.implicitWidth + 30); height: 32; radius: 16
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: pill.warn ? "#C2255C" : root.navy }
        Text { id: text; anchors.centerIn: parent; text: pill.label; textFormat: Text.PlainText; color: pill.warn ? "#C2255C" : root.navy; font { pixelSize: 13; bold: true } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    LazyLoader {
        active: root.kind !== ""
        PanelWindow {
            anchors { right: true; bottom: true }
            margins { right: 24; bottom: root.friend?.visible ? 210 : 24 }
            implicitWidth: 400; implicitHeight: card.height
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay            // above a full-screen game
            WlrLayershell.namespace: "sekai-guard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                id: card
                width: 400; height: Math.max(body.height, face.visible ? face.height : 0) + 32
                radius: 24; color: "#F4FBFF"; border { width: 4; color: root.navy }
                NumberAnimation on opacity { from: 0; to: 1; duration: 160 }
                ChibiSprite {
                    id: face
                    visible: !(root.friend?.visible ?? false)
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    size: 84; sheet: Qt.resolvedUrl("chibi/miyu.webp"); frame: root.kind === "second" ? 25 : 41
                }
                Column {
                    id: body
                    x: face.visible ? 106 : 20; y: 16; width: parent.width - x - 18; spacing: 7
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: root.kind ? root.t(root.kind, root.culprit ? root.care.name(root.culprit) : "") : ""; color: root.navy; font { pixelSize: 16; bold: true } }
                    Text { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: root.story; color: root.navy; font.pixelSize: 13 }
                    Text { visible: root.remark !== null; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: root.remark?.text ?? ""; color: root.remark?.bad ? "#C2255C" : root.navy; font { pixelSize: 13; bold: true } }
                    Row {
                        visible: root.remark === null || root.remark.bad
                        spacing: 8
                        Pill { main: true; warn: root.care?.sure === root.culprit?.id; label: root.culprit ? root.care.label(root.culprit) : ""; onClicked: root.close() }
                        Pill { label: root.t("keep"); onClicked: root.keep() }
                    }
                }
            }
        }
    }
}
