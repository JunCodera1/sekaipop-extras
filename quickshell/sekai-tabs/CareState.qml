// What makes the computer slow or full, shared by the care panel and the bar entry.
// Details come from ~/.local/bin/sekai-care, which runs only while someone is looking. In between, only the
// memory is read, a few times a minute.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_CARE") || Quickshell.env("HOME") + "/.local/bin/sekai-care"
    property bool looking: false     // somebody has the panel or the card open
    property bool vi: false
    property var now: null           // the last look
    property var programs: []
    property real share: 0           // memory in use, 0 to 1
    property bool tight: false       // about to run out
    property var found: null         // what can be cleaned
    property bool scanning: false
    property var picked: ({})
    property var notes: ({})         // program id -> { text, bad }
    property string busy: ""         // program id, or "clean"
    property string sure: ""         // what was pressed once
    property string stubborn: ""     // did not close when asked nicely
    property string result: ""
    property bool resultBad: false

    readonly property var words: ({
        title: ["Care", "Chăm máy"], memory: ["Memory", "RAM"], drive: ["System drive", "Ổ hệ thống"], heat: ["Processor", "CPU"], power: ["Battery", "Pin"],
        free: ["%1 free", "còn trống %1"], of: ["free of %1", "trống / %1"], away: ["not connected", "chưa cắm"], idle: ["connected, not mounted", "đã cắm, chưa gắn"], charging: ["charging", "đang sạc"], health: ["health %1", "độ bền %1"],
        cool: ["cool", "mát"], warm: ["warm", "ấm"], toohot: ["hot", "nóng"], tight: ["almost full", "sắp đầy"], fine: ["fine", "ổn"], little: ["little space left", "sắp hết chỗ"], swapped: ["%1 moved to the drive", "%1 đẩy sang ổ đĩa"],
        programs: ["Open programs", "App đang mở"], rest: ["Desktop and services: %1", "Màn hình và dịch vụ: %1"], cpu: ["processor %1", "CPU %1"], unseen: ["not looked at for %1", "%1 chưa ngó tới"],
        close: ["Close", "Tắt"], sure: ["Really?", "Tắt thật?"], sureme: ["Stop Claude?", "Tắt Claude?"], force: ["Force", "Ép tắt"], closing: ["Closing…", "Đang tắt…"], closed: ["Closed", "Đã tắt"],
        open: ["Still open, maybe asking to save", "Chưa tắt, có thể đang hỏi lưu"], tray: ["Window closed, still running", "Đã đóng cửa sổ, vẫn chạy ngầm"], gone: ["Already closed", "Đã tắt rồi"], failed: ["That did not work", "Không làm được"],
        clean: ["Clean up", "Dọn dẹp"], cleanit: ["Clean %1", "Dọn %1"], nothing: ["Nothing ticked", "Chưa chọn mục nào"], suretrash: ["Delete for good?", "Xóa hẳn nhé?"], cleaning: ["Cleaning…", "Đang dọn…"], cleaned: ["%1 freed", "Đã dọn %1"],
        skipped: ["%1 freed, skipped: %2", "Đã dọn %1, bỏ qua: %2"], scanning: ["Measuring…", "Đang đo…"], tidy: ["Nothing to clean", "Không có gì cần dọn"], busy: ["Close it first", "Tắt nó trước đã"], again: ["Made again when needed", "Tự tạo lại khi cần"],
        thumbnails: ["Picture previews", "Ảnh xem trước"], zen: ["Zen cache", "Cache của Zen"], firefox: ["Firefox cache", "Cache của Firefox"], chromium: ["Chromium cache", "Cache của Chromium"], chrome: ["Chrome cache", "Cache của Chrome"], brave: ["Brave cache", "Cache của Brave"],
        tools: ["Programming tools", "Công cụ lập trình"], toolsnote: ["npm, pip, Electron… download again", "npm, pip, Electron… sẽ tải lại"], trash: ["Trash", "Thùng rác"], trashnote: ["Cannot be undone", "Không lấy lại được"],
        downloads: ["Downloads: %1", "File tải về: %1"], old: ["%1 not touched for a month", "%1 đã hơn một tháng"], show: ["Open folder", "Mở thư mục"], more: ["Open the care panel", "Mở bảng chăm máy"], hint: ["Esc to close", "Esc để đóng"],
        hm: ["%1 h %2 min", "%1 giờ %2 phút"], m: ["%1 min", "%1 phút"]
    })
    function t(key, a, b) { return (words[key] ?? words.failed)[vi ? 1 : 0].replace("%1", () => a ?? "").replace("%2", () => b ?? "") }
    function size(n) {
        const units = ["B", "KB", "MB", "GB", "TB"]; let i = 0
        while (n >= 1000 && i < 4) { n /= 1000; i++ }
        return (n < 10 && i > 1 ? n.toFixed(1) : Math.round(n)) + " " + units[i]
    }
    function time(s) { const m = Math.max(1, Math.round(s / 60)); return m < 60 ? t("m", m) : t("hm", Math.floor(m / 60), m % 60) }
    function entry(p) { return p.class ? DesktopEntries.heuristicLookup(p.class) : null }
    function name(p) { return p.name || entry(p)?.name || p.class.split(".").pop() }
    function icon(p) { return Quickshell.iconPath(p.game ? "applications-games" : entry(p)?.icon ?? "", "application-x-executable") }
    function detail(p, unseen) {
        const a = [size(p.size)]
        if (p.cpu >= 1) a.push(t("cpu", Math.round(p.cpu) + "%"))
        if (unseen >= 600) a.push(t("unseen", time(unseen)))
        return a.join(" · ")
    }
    function label(p) { return sure === p.id ? t(stubborn === p.id ? "sure" : p.me ? "sureme" : "sure") : t(stubborn === p.id ? "force" : "close") }
    function note(id, text, bad) { const n = Object.assign({}, notes); if (text) n[id] = { text: text, bad: bad }; else delete n[id]; notes = n }

    function close(p) {
        if (busy) return
        if (sure !== p.id) { sure = p.id; unsure.restart(); return }         // unsaved work may be lost: ask once
        sure = ""; busy = p.id; note(p.id, t("closing"), false)
        closer.program = p.id; closer.command = [helper, "close", p.id].concat(stubborn === p.id ? ["force"] : []); closer.running = true
    }

    readonly property var ticked: found ? found.items.filter(i => picked[i.id] && !i.busy) : []
    readonly property real tickedSize: ticked.reduce((a, i) => a + i.size, 0)
    function pick(i) { if (busy || i.busy) return; const p = Object.assign({}, picked); p[i.id] = !p[i.id]; picked = p; sure = ""; result = "" }
    function measure() { if (!scanner.running) { scanning = true; scanner.running = true } }
    function clean() {
        if (busy || !ticked.length) return
        if (picked.trash && ticked.some(i => i.id === "trash") && sure !== "clean") { sure = "clean"; unsure.restart(); return }
        sure = ""; busy = "clean"; result = t("cleaning"); resultBad = false
        cleaner.command = [helper, "clean"].concat(ticked.map(i => i.id)); cleaner.running = true
    }
    function reset() { notes = ({}); sure = ""; stubborn = ""; result = ""; picked = ({}); found = null }

    Timer { id: unsure; interval: 4000; onTriggered: root.sure = "" }

    // ---- while somebody looks
    Process {
        running: root.looking
        command: [root.helper, "watch"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line)
                    root.vi = s.lang === "vi"; root.now = s; root.programs = s.programs
                    root.weigh(s.memory.total, s.memory.available, s.memory.waiting)
                } catch (e) { console.warn("sekai-care:", e) }
            }
        }
    }
    Process {
        id: scanner
        command: [root.helper, "scan"]
        stdout: StdioCollector { id: measured }
        onExited: {
            root.scanning = false
            try {
                const f = JSON.parse(measured.text), p = {}
                for (const i of f.items) p[i.id] = root.picked[i.id] ?? i.pick
                root.picked = p; root.found = f
            } catch (e) { root.found = { items: [], downloads: { path: "", size: 0, old: 0, count: 0 } } }
        }
    }
    Process {
        id: closer
        property string program
        stdout: StdioCollector { id: closed }
        onExited: {
            let r = { ok: false, code: "failed" }
            try { r = JSON.parse(closed.text) } catch (e) {}
            root.busy = ""
            root.stubborn = r.code === "open" || r.code === "tray" ? program : ""
            root.note(program, root.t(r.code), !r.ok)
            root.measure()                                          // a closed browser can be cleaned now
        }
    }
    Process {
        id: cleaner
        stdout: StdioCollector { id: cleaned }
        onExited: {
            let r = null
            try { r = JSON.parse(cleaned.text) } catch (e) {}
            root.busy = ""; root.resultBad = !r || r.code === "unknown"
            root.result = root.resultBad ? root.t("failed") : r.busy.length ? root.t("skipped", root.size(r.freed), r.busy.map(b => root.t(b)).join(", ")) : root.t("cleaned", root.size(r.freed))
            root.measure()
        }
    }

    // ---- the rest of the time
    function weigh(total, available, waiting) {
        if (!(total > 0)) return
        share = 1 - available / total
        // Used memory and a full swap file say little; hardly anything left, or programs waiting for memory, says a lot.
        if (available < total * 0.07 || waiting > 10) tight = true
        else if (available > total * 0.13 && waiting < 3) tight = false
    }
    FileView { id: meminfo; path: "/proc/meminfo"; printErrors: false; blockLoading: true }
    FileView { id: pressure; path: "/proc/pressure/memory"; printErrors: false; blockLoading: true }
    Timer {
        interval: 20000; repeat: true; triggeredOnStart: true; running: !root.looking
        onTriggered: {
            meminfo.reload(); pressure.reload()
            const m = meminfo.text(), n = k => Number((m.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) ?? [])[1])
            root.weigh(n("MemTotal"), n("MemAvailable"), Number((pressure.text().match(/avg60=([\d.]+)/) ?? [])[1] ?? 0))
        }
    }
}
