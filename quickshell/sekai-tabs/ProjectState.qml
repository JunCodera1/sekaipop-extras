// The projects and what can be done with them, shared by the board and the bar entry.
// All the work is done by ~/.local/bin/sekai-projects, which runs only when somebody looks. Projects that were
// started run as services of their own, so nothing here has to stay for them.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_PROJECTS") || Quickshell.env("HOME") + "/.local/bin/sekai-projects"
    property bool vi: false
    property bool ready: false       // looked at least once
    property bool failed: false
    readonly property bool looking: looker.running
    property bool terminal: true
    property var editors: []
    property var items: []
    property string busy: ""         // folder that is being opened
    property string note: ""         // about the last action, for the project in noteFor
    property string noteFor: ""
    readonly property var shown: items.filter(p => !p.hidden)
    readonly property var hidden: items.filter(p => p.hidden)
    readonly property var waiting: shown.filter(p => risk(p) > 0)

    property bool watching: false    // somebody has the board or the card open
    property var runs: []            // what was started from here
    property int running: 0
    property var ports: []
    property string logOf: ""        // the run whose words are shown
    property var spoken: []
    readonly property var staying: ["hide", "unhide", "run", "stop", "command"]      // after these the board stays open

    signal done(string tool, bool ok)
    signal crashed(string name)

    readonly property var words: ({
        title: ["Projects", "Dự án"], none: ["No projects found", "Chưa tìm thấy dự án nào"], looking: ["Looking…", "Đang xem…"], broke: ["Could not look at the projects", "Không xem được các dự án"], nomatch: ["Nothing matches", "Không có dự án nào khớp"],
        search: ["Type to search", "Gõ để tìm"], more: ["Open the project board", "Mở bảng dự án"], hint: ["Arrows to choose, Enter to open, Ctrl+Enter to run, Esc to close", "Phím mũi tên để chọn, Enter để mở, Ctrl+Enter để chạy, Esc để đóng"],
        clean: ["All pushed", "Đã đẩy hết"], cleanlocal: ["All committed", "Đã commit hết"], changed: ["%1 not committed", "%1 mục chưa commit"], unpushed: ["%1 not pushed", "%1 commit chưa đẩy"], local: ["only on this computer", "chỉ có trên máy này"],
        empty: ["no commits yet", "chưa có commit"], stash: ["%1 stashed", "%1 lần cất tạm (stash)"], behind: ["%1 behind", "chậm %1 commit"], unread: ["Git could not read it", "Git không đọc được"], branch: ["Branch %1", "Nhánh %1"], detached: ["On no branch", "Không ở nhánh nào"],
        files: ["Not committed", "Chưa commit"], commits: ["Not pushed", "Chưa đẩy"], folders: ["Working folders", "Thư mục làm việc"], others: ["and %1 more", "và %1 mục nữa"], last: ["Last commit: %1", "Commit cuối: %1"],
        asof: ["Compared with what was fetched %1", "So với lần đồng bộ (fetch) %1"], never: ["Never fetched since it was set up", "Chưa đồng bộ (fetch) lần nào từ khi tạo"], nothing: ["Nothing waiting here", "Không còn gì dở dang"],
        nowhere: ["This project has no remote. If this drive breaks, it is gone.", "Dự án này chưa có kho trên mạng. Ổ máy hỏng là mất."],
        shell: ["Terminal", "Terminal"], folder: ["Folder", "Thư mục"], hide: ["Hide", "Ẩn đi"], unhide: ["Show again", "Hiện lại"], hiddens: ["%1 hidden", "%1 đang ẩn"],
        run: ["Run", "Chạy"], stop: ["Stop", "Dừng"], running: ["Running", "Đang chạy"], stopping: ["Stopping…", "Đang dừng…"], crashed: ["Stopped with an error", "Đã dừng vì lỗi"], over: ["Finished", "Đã xong"], starting: ["Starting…", "Đang khởi động…"], log: ["Log", "Log"], forget: ["Dismiss", "Bỏ qua"],
        port: ["port %1", "cổng %1"], install: ["Install its packages first", "Cài thư viện của nó trước đã"], missing: ["node_modules is missing: run “install” first", "Thiếu node_modules: chạy “install” trước"], inwindow: ["opens in a terminal", "mở trong terminal"], silent: ["Nothing said yet", "Chưa có gì"],
        taken: ["Port %1 is already used", "Cổng %1 đang bị chiếm"], by: ["by %1", "bởi %1"], own: ["My command", "Lệnh của tôi"], edit: ["Edit command", "Sửa lệnh"], save: ["Save", "Lưu"], cancel: ["Cancel", "Thôi"], terminalmode: ["In a terminal", "Trong terminal"], emptyremoves: ["Leave it empty to go back to the found commands", "Để trống để quay lại lệnh tự tìm"], norun: ["No command found. Add your own.", "Chưa tìm ra lệnh chạy. Bạn tự thêm nhé."],
        week: ["Week", "Tuần"], ports: ["Ports", "Cổng"], openports: ["Open ports", "Cổng đang mở"], service: ["system service", "dịch vụ hệ thống"], lan: ["reachable from the network", "máy khác trong mạng vào được"], onlyhere: ["this computer only", "chỉ máy này"], noports: ["No open ports", "Không có cổng nào mở"],
        opening: ["Opening…", "Đang mở…"], failure: ["That did not work", "Không làm được"], noeditor: ["No code editor found", "Không thấy trình viết code nào"], unknown: ["It is no longer there", "Dự án không còn ở đó"], settings: ["projects.json cannot be read", "Không đọc được projects.json"],
        now: ["just now", "vừa xong"], min: ["%1 min ago", "%1 phút trước"], hour: ["%1 h ago", "%1 giờ trước"], day: ["yesterday", "hôm qua"], days: ["%1 days ago", "%1 ngày trước"], months: ["%1 months ago", "%1 tháng trước"], month: ["a month ago", "tháng trước"], years: ["over a year ago", "hơn một năm trước"]
    })
    function t(key, a) { return (words[key] ?? words.failure)[vi ? 1 : 0].replace("%1", () => a ?? "") }
    function ago(s) {
        const d = Math.max(0, Date.now() / 1000 - s)
        if (d < 120) return t("now")
        if (d < 3600) return t("min", Math.floor(d / 60))
        if (d < 86400) return t("hour", Math.floor(d / 3600))
        const n = Math.floor(d / 86400)
        return n === 1 ? t("day") : n < 31 ? t("days", n) : n < 61 ? t("month") : n < 365 ? t("months", Math.floor(n / 30.4)) : t("years")
    }
    function changed(p) { return p.trees.reduce((a, x) => a + x.changed, 0) }
    // 2: commits, or a whole project, that exist nowhere else; 1: something is unfinished
    function risk(p) { return p.unpushed > 0 || p.ok && !p.remote && (!p.empty || changed(p) > 0) ? 2 : !p.ok || changed(p) > 0 || p.stash > 0 ? 1 : 0 }
    function runsOf(p) { return runs.filter(r => r.project === p.path) }
    function runNow(p) { return runs.find(r => r.project === p.path && (r.state === "running" || r.state === "stopping")) ?? null }
    function runWords(r) {
        if (r.state === "stopping") return t("stopping")
        if (r.state === "failed") return t("crashed")
        if (r.state === "done") return t("over")
        return [t("running"), r.ports.length ? t("port", r.ports[0]) : "", span(Date.now() / 1000 - r.since), r.memory ? size(r.memory) : ""].filter(s => s).join(" · ")
    }
    function span(s) { return s < 60 ? "" : s < 3600 ? Math.floor(s / 60) + (vi ? " phút" : " min") : Math.floor(s / 3600) + (vi ? " giờ" : " h") }
    function size(n) { return n < 1e9 ? Math.round(n / 1e6) + " MB" : (n / 1e9).toFixed(1) + " GB" }
    function clashWords(c) { return t("taken", c.port) + (c.by ? " " + t("by", c.by) : "") }
    function status(p) {
        const a = p.ok ? [] : [t("unread")], n = changed(p)
        if (n) a.push(t("changed", n))
        if (p.unpushed) a.push(t("unpushed", p.unpushed))
        if (p.empty) a.push(t("empty")); else if (p.ok && !p.remote) a.push(t("local"))
        if (p.stash) a.push(t("stash", p.stash))
        return a.length ? a.join(" · ") : t("clean")
    }
    function branch(x) { return x.branch ? t("branch", x.branch) : t("detached") }
    // without accents: an input method for Vietnamese turns "data" into "dât" while you type
    function plain(text) { return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/đ/g, "d") }
    function find(text) {
        const want = plain(text).trim().split(/\s+/)
        return p => want.every(w => plain(p.short + " " + p.kind + " " + p.trees.map(x => x.branch + " " + x.path.split("/").pop()).join(" ")).includes(w))
    }
    function editor(p) { return editors.find(e => e.id === p.with) ?? editors.find(e => e.id === "idea" && (p.kind === "Java" || p.kind === "Android")) ?? editors[0] ?? null }

    function take(text) {
        try {
            const s = JSON.parse(text)
            root.vi = s.lang === "vi"; root.editors = s.editors; root.terminal = s.terminal; root.items = s.projects; root.ready = true; root.failed = false
            return true
        } catch (e) { return false }
    }
    function look() { if (!looker.running) looker.running = true }
    function reset() { note = ""; noteFor = "" }
    function open(p, tool, path) {
        if (busy || !p) return
        busy = path || p.path; noteFor = p.path; note = t("opening")
        action.tool = tool; action.command = [helper, "open", busy].concat(tool ? [tool] : []); action.running = true
    }
    function run(p, tree, target) {
        if (busy || !p || !target) return
        busy = tree; noteFor = p.path; note = t("starting"); logOf = ""
        action.tool = "run"; action.command = [helper, "run", tree, target.id]; action.running = true
    }
    function stop(r) {
        if (busy) return
        busy = r.tree; noteFor = r.project; note = ""; if (logOf === r.id) logOf = ""
        action.tool = "stop"; action.command = [helper, "stop", r.id]; action.running = true
    }
    function command(p, tree, text, inTerminal) {
        if (busy || !p) return
        busy = tree; noteFor = p.path; note = ""
        action.tool = "command"; action.command = [helper, "command", tree, inTerminal ? "window" : "quiet", text]; action.running = true
    }
    function visit(port) { Quickshell.execDetached(["xdg-open", "http://localhost:" + Number(port)]) }
    function readLog(id) { logOf = id; spoken = []; if (id) refreshLog() }
    function refreshLog() { if (!talker.running && logOf) { talker.command = [helper, "log", logOf]; talker.running = true } }
    function lookAtPorts() { if (!porter.running) porter.running = true }
    function hide(p, on) {
        if (busy || !p) return
        busy = p.path; noteFor = p.path; note = ""
        action.tool = "hide"; action.command = [helper, on ? "hide" : "unhide", p.path]; action.running = true
    }

    // what was seen last time, while the new look is on its way
    FileView { path: Quickshell.env("XDG_RUNTIME_DIR") + "/sekai-projects.json"; printErrors: false; onLoaded: if (!root.ready) root.take(text()) }
    Process {
        id: looker
        command: [root.helper, "look"]
        stdout: StdioCollector { id: seen }
        onExited: if (!root.take(seen.text)) root.failed = true
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: root.watching; onTriggered: { if (!checker.running) checker.running = true; root.refreshLog() } }
    Process {
        id: checker
        command: [root.helper, "runs"]
        stdout: StdioCollector { id: checked }
        onExited: {
            try {
                const old = root.runs, now = JSON.parse(checked.text).runs
                root.runs = now
                if (!root.newsSeen) news.reload()
                // packages were installed, or files were written: look again
                if (old.some(r => r.state === "running" && now.find(n => n.id === r.id)?.state !== "running")) root.look()
                for (const r of now) if (r.state === "failed" && old.find(o => o.id === r.id)?.state === "running" && !root.logOf) root.readLog(r.id)
            } catch (e) {}
        }
    }
    Process {
        id: talker
        stdout: StdioCollector { id: talk }
        onExited: { try { const l = JSON.parse(talk.text).lines; if (l.length !== root.spoken.length || l[l.length - 1] !== root.spoken[root.spoken.length - 1]) root.spoken = l } catch (e) {} }
    }
    Process {
        id: porter
        command: [root.helper, "ports"]
        stdout: StdioCollector { id: harbour }
        onExited: { try { root.ports = JSON.parse(harbour.text).ports } catch (e) {} }
    }
    // written when something starts or ends, also while nobody looks
    property bool newsSeen: false
    property real heard: Date.now() / 1000
    FileView {
        id: news
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/sekai-runs/news"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.newsSeen = true
            try {
                const n = JSON.parse(text()), e = n.ended
                root.running = n.running
                if (e && e.time > root.heard) { root.heard = e.time; if (e.bad) root.crashed(e.name) }
            } catch (x) {}
        }
        onLoadFailed: { root.newsSeen = false; root.running = 0 }
    }
    Process {
        id: action
        property string tool
        stdout: StdioCollector { id: said }
        onExited: {
            let r = { ok: false, code: "failure" }
            try { r = JSON.parse(said.text) } catch (e) {}
            root.busy = ""; root.note = r.ok ? "" : root.t(r.code)
            if (r.ok && (tool === "hide" || tool === "command")) root.look()
            if (tool === "run" || tool === "stop") { if (r.ok && tool === "run") root.look(); checker.running = true; news.reload() }
            root.done(tool, r.ok)
        }
    }
}
