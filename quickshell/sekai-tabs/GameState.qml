// The games and what can be done with them, shared by the hub and the bar entry.
// All the work is done by ~/.local/bin/sekai-games, whose daemon writes the file read here.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_GAMES") || Quickshell.env("HOME") + "/.local/bin/sekai-games"
    property bool vi: false
    property bool awake: false
    property bool mode: true         // game mode may act while a game runs
    property bool still: false       // the video wallpaper is off because of a game
    property string tight: ""        // the running game is short of "memory" or "video" memory
    property bool watched: true      // the daemon is there
    property var items: []
    property var notes: ({})         // game id -> { text, bad }
    property string busy: ""         // id of the game an action runs for
    property string sure: ""         // id of the game whose Close button was pressed once
    readonly property var playing: items.filter(g => g.state === "playing")
    readonly property var loading: items.filter(g => g.state === "downloading")

    signal done(string verb, string id, bool ok)

    readonly property var words: ({
        title: ["Game Hub", "Game Hub"], none: ["No games found", "Chưa tìm thấy game nào"], off: ["The game watcher is not running", "Phần theo dõi game chưa chạy"],
        play: ["Play", "Chơi"], show: ["Show", "Hiện game"], stop: ["Close", "Đóng"], sure: ["Really close?", "Đóng thật?"], launcher: ["Open launcher", "Mở launcher"], resume: ["Continue", "Tải tiếp"],
        ready: ["Ready to play", "Sẵn sàng"], playing: ["Playing now", "Đang chơi"], absent: ["Not installed", "Chưa cài"], drive: ["Drive not connected: %1", "Chưa kết nối ổ %1"],
        partial: ["%1 of %2 downloaded", "Đã tải %1 / %2"], unfinished: ["Needs an update", "Cần cập nhật"], downloading: ["%1 of %2", "%1 / %2"], speed: ["%1/s", "%1/giây"], left: ["%1 left", "còn %1"],
        played: ["%1 played", "Đã chơi %1"], hm: ["%1 h %2 min", "%1 giờ %2 phút"], m: ["%1 min", "%1 phút"], awake: ["Staying awake", "Đang giữ máy thức"], modeon: ["Game mode: on", "Chế độ game: bật"], modeoff: ["Game mode: off", "Chế độ game: tắt"], still: ["wallpaper resting", "hình nền đang nghỉ"],
        starting: ["Starting…", "Đang mở…"], closing: ["Closing…", "Đang đóng…"], nostart: ["It did not start", "Không mở được game"], failed: ["That did not work", "Không làm được"],
        notrunning: ["It is not running", "Game không chạy"], hint: ["Arrows to choose, Enter to play, Esc to close", "Phím mũi tên để chọn, Enter để chơi, Esc để đóng"]
    })
    function t(key, a, b) { return (words[key] ?? words.failed)[vi ? 1 : 0].replace("%1", () => a ?? "").replace("%2", () => b ?? "") }
    function size(n) {
        const units = ["B", "KB", "MB", "GB", "TB"]; let i = 0
        while (n >= 1000 && i < 4) { n /= 1000; i++ }
        return (n < 10 && i > 1 ? n.toFixed(1) : Math.round(n)) + " " + units[i]
    }
    function time(s) { const m = Math.max(1, Math.round(s / 60)); return m < 60 ? t("m", m) : t("hm", Math.floor(m / 60), m % 60) }
    function share(g) { return g.all > 0 ? Math.max(0, Math.min(1, g.have / g.all)) : 0 }
    function status(g) {
        if (g.state === "drive") return t("drive", g.drive.split("/").pop())
        if (g.state === "partial") return g.all > 0 ? t("partial", size(g.have), size(g.all)) : t("unfinished")
        if (g.state === "downloading") return (g.all > 0 ? t("downloading", size(g.have), size(g.all)) : t("partial", size(g.have), "?"))
        return t(g.state)
    }
    function detail(g) {
        if (g.state === "downloading") return g.speed > 0 ? t("speed", size(g.speed)) + ", " + t("left", time(g.left)) : ""
        return g.seconds >= 60 ? t("played", time(g.seconds)) : ""
    }
    function label(g) { return g.state === "playing" ? t("show") : g.state === "downloading" || g.state === "absent" ? t("launcher") : g.state === "partial" ? t("resume") : g.launcher ? t("launcher") : t("play") }
    function usable(g) { return g.state !== "drive" }
    function note(id, text, bad) { const n = Object.assign({}, notes); if (text) n[id] = { text: text, bad: bad }; else delete n[id]; notes = n }
    function act(verb, g) {
        if (busy || !g || verb === "play" && !usable(g)) return
        if (verb === "stop" && sure !== g.id) { sure = g.id; unsure.restart(); return }     // unsaved progress may be lost: ask once
        sure = ""; busy = g.id; note(g.id, t(verb === "stop" ? "closing" : "starting"), false)
        action.verb = verb; action.game = g.id; action.command = [helper, verb, g.id]; action.running = true
    }
    function setMode(on) { mode = on; switcher.command = [helper, "mode", on ? "on" : "off"]; switcher.running = true }
    function reset() { notes = ({}); sure = "" }

    Timer { id: unsure; interval: 4000; onTriggered: root.sure = "" }
    FileView {
        id: file
        path: Quickshell.env("SEKAI_GAMES_STATE") || Quickshell.env("XDG_RUNTIME_DIR") + "/sekai-games.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const s = JSON.parse(text())
                root.vi = s.lang === "vi"; root.awake = s.awake; root.mode = s.mode ?? true; root.still = s.still ?? false; root.items = s.games; root.tight = s.tight ?? ""; root.watched = true
            } catch (e) { console.warn("sekai-games:", e) }
        }
        onLoadFailed: { root.items = []; root.tight = ""; root.watched = false }
    }
    // before the watcher has started there is no file to watch
    Timer { interval: 5000; repeat: true; running: root.items.length === 0; onTriggered: file.reload() }
    Process { id: switcher }
    Process {
        id: action
        property string verb; property string game
        stdout: StdioCollector { id: said }
        onExited: {
            let r = { ok: false, code: "failed" }
            try { r = JSON.parse(said.text) } catch (e) {}
            root.busy = ""
            if (r.ok) root.note(game, ""); else root.note(game, root.t(r.code === "drive" ? "failed" : r.code), true)
            root.done(verb, game, r.ok)
        }
    }
}
