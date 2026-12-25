// A small friend at the bottom of the screen: sleeps when you are away, dances to music, sweats when the
// processor is hot, cheers when a game has downloaded. Click to pat, drag to move, right-click to send away.
//
// The character is Miyu by Ryu JaeHyun (CC BY 4.0, see chibi/CREDITS.md).
//
// It must stay cheap: a window that keeps drawing slows the whole desktop down. So it moves in a few steps a
// second, stands still when nothing happens, and is not there at all behind a full-screen window.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Scope {
    id: root
    property var games: null         // GameState
    property var care: null          // CareState
    property var projects: null      // ProjectState
    readonly property bool vi: games?.vi ?? false
    readonly property color navy: "#4B4A6E"
    readonly property string home: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/sekai-extras"
    readonly property bool visible: saved.loaded && conf.on && !(ToplevelManager.activeToplevel?.fullscreen ?? false)

    readonly property bool music: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool away: idle.isIdle
    property bool hot: false
    readonly property var battery: UPower.displayDevice
    readonly property bool hungry: battery !== null && battery.isLaptopBattery && UPower.onBattery && battery.percentage < 0.15
    property string cheering: ""     // happy or wave, for a moment
    property string forced: ""       // for pictures and tests
    readonly property string mood: forced || (cheering ? cheering : away ? "sleep" : hot ? "hot" : music ? "dance" : hungry ? "hungry" : "calm")

    property string line: ""         // what the bubble says
    readonly property var lines: ({
        pat: [["Hehe~", "Nya!", "That tickles!", "Let's do our best!", "You're doing great!", "Drink some water!"], ["Hehe~", "Nya!", "Nhột quá à!", "Cùng cố gắng nha!", "Bạn giỏi lắm!", "Uống nước chưa đó?"]],
        back: [["Welcome back!", "You're back!"], ["Mừng bạn quay lại!", "Bạn về rồi!"]],
        late: [["It's late… sleep soon?", "Yawn… still up?"], ["Khuya rồi, ngủ thôi~", "Oáp… chưa ngủ hả?"]],
        hot: [["So hot…"], ["Nóng quá…"]], hungry: [["Hungry… plug me in?"], ["Đói pin rồi, cắm sạc nha?"]],
        full: [["I can hardly move… Ctrl+Super+X?", "Memory is almost full!"], ["Chật quá… bấm Ctrl+Super+X nha?", "RAM sắp đầy rồi!"]],
        forgot: [["%1 is still open. Forgot it?"], ["%1 vẫn mở kìa, quên tắt hả?"]],
        crash: [["Oh no, %1 stopped! Ctrl+Super+P?", "%1 has an error…"], ["Ôi, %1 dừng mất rồi! Ctrl+Super+P?", "%1 bị lỗi rồi…"]],
        week: [["The week is over! See it in Ctrl+Super+P", "What a week! Ctrl+Super+P, Week"], ["Hết tuần rồi! Xem lại: Ctrl+Super+P nha", "Tuần này làm nhiều ghê! Ctrl+Super+P, Tuần"]],
        ready: [["%1 is ready!"], ["%1 tải xong rồi!"]], bye: [["Ctrl+Super+C to call me back!"], ["Ctrl+Super+C để gọi mình lại nha!"]], hello: [["Hi there!"], ["Chào bạn!"]]
    })
    function say(key, name) {
        const all = lines[key][vi ? 1 : 0]
        line = all[Math.floor(Math.random() * all.length)].replace("%1", () => name ?? "")
        hush.interval = 2500 + line.length * 60; hush.restart()
    }
    function cheer(how, key, name) { cheering = how; calm.interval = how === "wave" ? 2400 : 1800; calm.restart(); say(key, name) }
    function toggle() { conf.on = !conf.on; saved.writeAdapter(); if (conf.on) cheer("wave", "hello") }

    onAwayChanged: if (!away) { const h = new Date().getHours(); cheer("wave", h < 5 ? "late" : "back") }
    onHotChanged: if (hot) say("hot")
    onHungryChanged: if (hungry) say("hungry")
    // memory about to run out: once, and again only after an hour
    property real toldFull: 0
    readonly property bool full: (care?.tight ?? false) && !away
    onFullChanged: if (full && Date.now() - toldFull > 3600e3) { toldFull = Date.now(); say("full") }
    // a game nobody has looked at for an hour: once, until it has been looked at again
    property var told: ({})
    function remind() {
        const next = {}
        for (const g of games?.items ?? []) {
            if (!(g.unseen >= 3600)) continue
            if (told[g.id]) next[g.id] = true
            else if (!away && visible && line === "") { next[g.id] = true; say("forgot", g.name) }
        }
        told = next
    }
    // Sunday evening, once: the week can be looked at. Not during a game or while you are away.
    function weekly(now) {
        const id = Qt.formatDate(now, "yyyy-MM-dd")
        if (now.getDay() !== 0 || now.getHours() < 19 || conf.week === id || away || !visible || line !== "" || (games?.items ?? []).some(g => g.state === "playing")) return
        conf.week = id; saved.writeAdapter(); say("week")
    }
    Timer { interval: 600000; repeat: true; running: root.visible; onTriggered: root.weekly(new Date()) }
    Timer { id: hush; onTriggered: root.line = "" }
    Timer { id: calm; interval: 1800; onTriggered: root.cheering = "" }
    Connections { target: root.projects; function onCrashed(name) { root.say("crash", name) } }
    Connections {
        target: root.games
        property var before: ({})
        function onItemsChanged() {
            const now = {}
            for (const g of root.games.items) {
                // "partial" in between is only a pause
                const was = before[g.id]
                if (was === "downloading" && g.state === "ready") root.cheer("happy", "ready", g.name)
                now[g.id] = g.state === "partial" && was === "downloading" ? was : g.state
            }
            before = now
            root.remind()
        }
    }

    // awake as long as you touch something; keeps you company for longer while music plays
    IdleMonitor { id: idle; enabled: conf.on; timeout: root.music ? 900 : 180; respectInhibitors: false }

    FileView {
        id: saved
        property bool loaded: false
        path: root.home + "/chibi.json"
        printErrors: false; blockLoading: true
        onLoaded: loaded = true
        onLoadFailed: loaded = true          // first time: the values below
        JsonAdapter { id: conf; property bool on: true; property real place: 0.93; property int size: 150; property string week: "" }
    }

    // your own pictures instead: chibi/calm.png, sleep.gif, …
    property var own: ({})
    Process {
        running: true
        command: ["sh", "-c", "cd \"$1\" 2>/dev/null && ls -1", "sh", root.home + "/chibi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {}
                for (const f of text.split("\n")) { const m = f.match(/^(calm|sleep|dance|hot|hungry|happy|wave|spritesheet)\.(png|gif|webp|jpg|svg)$/); if (m) found[m[1]] = "file://" + encodeURI(root.home + "/chibi/" + f) }
                root.own = found
            }
        }
    }

    // processor temperature, with some distance between "hot" and "fine again"
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat \"$h/name\") in k10temp|zenpower|coretemp|cpu_thermal) echo \"$h/temp1_input\"; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: heat.path = text.trim() }
    }
    FileView { id: heat; printErrors: false; onLoaded: { const c = parseInt(text()) / 1000; if (c >= 90) root.hot = true; else if (c < 80) root.hot = false } }
    Timer { interval: 10000; repeat: true; running: root.visible && heat.path !== ""; onTriggered: heat.reload() }

    GlobalShortcut { appid: "sekai-tabs"; name: "chibi"; onPressed: root.toggle() }
    IpcHandler {
        target: "chibi"
        function toggle(): void { root.toggle() }
        function pat(): void { root.cheer("happy", "pat") }
        function mood(name: string): void { root.forced = name === "auto" ? "" : name }
        function status(): string { return "visible=" + root.visible + " mood=" + root.mood + " music=" + root.music + " away=" + root.away + " hot=" + root.hot + " hungry=" + root.hungry + " place=" + conf.place + " line=" + root.line }
    }

    LazyLoader {
        active: root.visible
        PanelWindow {
            id: strip                // the whole width, so that dragging never moves a window; only the character takes clicks
            anchors { left: true; right: true; bottom: true }
            implicitHeight: art.height + 82
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "sekai-chibi"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { item: body }

            Item {
                id: body
                readonly property real room: strip.width - width
                width: art.width; height: art.height
                x: Math.round(Math.max(0, Math.min(1, conf.place)) * room)
                y: strip.height - height + hop
                property real hop: 0
                property int step: 0

                // ---- which pictures, and how long each: a few a second, and none at all when calm
                readonly property var acts: ({
                    dance: [170, [48, 49, 48, 51, 53, 50, 53, 50, 25, 26, 25, 26, 32, 33, 34, 35]], happy: [120, [32, 33, 34, 34, 35, 36]],
                    wave: [200, [24, 25, 26, 25, 26, 27]], sleep: [1100, [3, 3]], hot: [420, [41, 42, 41, 43]], hungry: [900, [40, 44, 45, 47]],
                    right: [80, [8, 9, 10, 11, 12, 13, 14, 15]], left: [80, [16, 17, 18, 19, 20, 21, 22, 23]],
                    blink: [120, [3]], smile: [260, [1, 1]], think: [420, [64, 66, 65, 65, 67, 64]], look: [500, [56, 58, 59, 57]]
                })
                property string pastime: ""      // what calm is doing for a moment
                readonly property string act: mouse.moving ? mouse.way : root.mood === "calm" ? pastime : root.mood
                readonly property var plan: acts[act] ?? null
                onActChanged: step = 0
                Timer {
                    interval: body.plan ? body.plan[0] : 1000; repeat: true; running: body.plan !== null
                    onTriggered: if (body.act === body.pastime && body.step >= body.plan[1].length - 1) body.pastime = ""; else body.step++
                }
                Timer {
                    interval: 2500 + Math.random() * 3500
                    running: root.mood === "calm" && body.pastime === "" && !mouse.moving
                    onTriggered: { const n = Math.random(); body.pastime = n < 0.72 ? "blink" : n < 0.84 ? "smile" : n < 0.92 ? "think" : "look" }
                }
                Connections { target: root; function onMoodChanged() { body.pastime = "" } }
                SequentialAnimation {
                    running: root.mood === "happy"; loops: 3
                    NumberAnimation { target: body; property: "hop"; to: -26; duration: 160; easing.type: Easing.OutQuad }
                    NumberAnimation { target: body; property: "hop"; to: 0; duration: 190; easing.type: Easing.InQuad }
                    PauseAnimation { duration: 90 }
                    onStopped: body.hop = 0
                }

                ChibiSprite {
                    id: art
                    visible: !picture.visible
                    size: conf.size
                    sheet: root.own.spritesheet ?? Qt.resolvedUrl("chibi/miyu.webp")
                    frame: body.plan ? body.plan[1][body.step % body.plan[1].length] : 6
                    readonly property bool odd: body.step % 2 === 1
                    transform: [
                        Scale { origin.y: art.height; yScale: (body.act === "sleep" || body.act === "hungry") && art.odd ? 0.985 : 1 },
                        Rotation { origin.x: art.width / 2; origin.y: art.height; angle: body.act === "dance" ? (body.step % 4 < 2 ? 3 : -3) : body.act === "sleep" ? 3 : 0 }
                    ]
                }
                AnimatedImage {
                    id: picture
                    readonly property string file: root.own[root.mood] ?? root.own.calm ?? ""
                    visible: file !== ""; source: file
                    anchors.fill: parent; fillMode: Image.PreserveAspectFit; verticalAlignment: Image.AlignBottom; smooth: true; mipmap: true
                }

                // notes, z's and hearts beside the head
                Repeater {
                    model: root.mood === "dance" ? ["♪", "♫"] : root.mood === "sleep" ? ["z", "Z"] : root.mood === "happy" ? ["♥", "♥"] : root.mood === "hot" ? ["💦"] : []
                    Text {
                        required property string modelData
                        required property int index
                        readonly property int t: (body.step + index * 3) % 6
                        x: body.width * (root.mood === "sleep" ? 0.74 + index * 0.1 : root.mood === "hot" ? 0.8 : index ? 0.9 : -0.04); y: body.height * 0.2 - t * 4 - index * 8
                        text: modelData; opacity: 1 - t / 7
                        color: root.mood === "happy" ? "#FF6F96" : root.mood === "dance" ? (index ? "#FF6F96" : "#12B3AA") : root.navy
                        style: Text.Outline; styleColor: "white"
                        font { pixelSize: conf.size * (0.14 + index * 0.03); bold: true }
                    }
                }
                Rectangle {
                    visible: root.line !== ""
                    x: Math.max(8 - body.x, Math.min(body.room + body.width - 8 - width - body.x, (body.width - width) / 2))
                    y: -height - 6; width: words.implicitWidth + 26; height: 34; radius: 17
                    color: "#F4FBFF"; border { width: 3; color: root.navy }
                    Text { id: words; anchors.centerIn: parent; text: root.line; textFormat: Text.PlainText; color: root.navy; font { pixelSize: 13; bold: true } }
                }
                MouseArea {
                    id: mouse
                    property real from: 0
                    property bool moving: false
                    property string way: "right"
                    anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                    onPressed: m => { from = m.x; moving = false }
                    onPositionChanged: m => {
                        if (!(pressedButtons & Qt.LeftButton) || !moving && Math.abs(m.x - from) < 8) return
                        moving = true
                        if (Math.abs(m.x - from) > 2) way = m.x > from ? "right" : "left"
                        conf.place = Math.max(0, Math.min(1, (body.x + m.x - from) / body.room))
                    }
                    onReleased: m => {
                        if (moving) { moving = false; saved.writeAdapter() }
                        else if (m.button === Qt.LeftButton) root.cheer("happy", "pat")
                        else { root.say("bye"); leave.start() }
                    }
                    onCanceled: moving = false
                }
                Timer { id: leave; interval: 2200; onTriggered: { conf.on = false; saved.writeAdapter() } }
            }
        }
    }
}
