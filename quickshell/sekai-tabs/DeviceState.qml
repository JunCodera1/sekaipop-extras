// What is plugged in and what can be done with it, shared by the panel and the bar entry.
// All the work is done by ~/.local/bin/sekai-devices.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_DEVICES") || Quickshell.env("HOME") + "/.local/bin/sekai-devices"
    property bool active: true       // watch only while somebody shows it
    property bool loaded: false
    property bool vi: false
    property var items: []           // drives, then phones
    property var lost: []            // pulled out while in use, and still mounted: [{ path, name, device, since }]
    property var notes: ({})         // device id -> { text, bad }
    property string busy: ""         // "verb id" while an action runs
    property var message: null       // { text, bad } about a device that is gone

    signal plugged(var ids)
    signal unplugged(bool badly)
    signal done(string verb, var device, bool ok)

    readonly property var words: ({
        open: ["Open", "Mở"], eject: ["Safely remove", "Tháo an toàn"], files: ["Files", "Xem file"], mirror: ["Mirror screen", "Chiếu màn hình"],
        title: ["Devices", "Thiết bị"], none: ["Nothing is plugged in", "Chưa cắm thiết bị nào"], drive: ["USB drive", "Ổ USB"], card: ["Memory card", "Thẻ nhớ"],
        free: ["%1 free of %2", "Còn trống %1 / %2"], locked: ["%1, encrypted", "%1, đã mã hóa"], blank: ["No readable files on it", "Không có phân vùng đọc được"],
        phone: ["Phone", "Điện thoại"], isfixed: ["Always connected, so it cannot be removed here", "Ổ gắn cố định, không tháo ở đây"],
        wait: ["Working…", "Đang làm…"], writing: ["Writing the last data, do not unplug yet…", "Đang ghi nốt dữ liệu, khoan rút…"],
        safe: ["%1: safe to unplug now", "%1: rút được rồi"], pulled: ["%1 was unplugged without being removed safely. Check the files you copied last.", "%1 bị rút khi chưa tháo an toàn. Hãy kiểm tra lại các file vừa chép."],
        inuse: ["Not removed: still in use", "Chưa tháo được: đang có chương trình dùng"], inuseby: ["Not removed: in use by %1", "Chưa tháo được: %1 đang dùng"],
        gone: ["It is no longer there", "Thiết bị không còn ở đó"], fixed: ["This drive is always connected", "Ổ này gắn cố định"], mountfail: ["Could not open this drive", "Không mở được ổ này"], lost: ["It was pulled out while in use, and has to be brought back first (see the card)", "Ổ bị rút khi đang dùng, cần gắn lại trước (xem thẻ bên cạnh)"],
        filehint: ["Empty? Unlock the phone and choose \"File transfer\"", "Trống? Mở khóa máy rồi chọn \"Truyền tệp\""],
        nofiles: ["Choose \"File transfer\" on the phone first", "Hãy chọn \"Truyền tệp\" trên điện thoại trước"], nodolphin: ["Needs Dolphin and kio-extras", "Cần có Dolphin và kio-extras"],
        noscrcpy: ["Needs scrcpy and android-tools", "Cần có scrcpy và android-tools"], nodebug: ["Turn on USB debugging on the phone first", "Hãy bật Gỡ lỗi USB trên điện thoại trước"],
        unauthorized: ["Allow this computer on the phone, then try again", "Hãy bấm Cho phép trên điện thoại rồi thử lại"], mirrorfail: ["Could not show the screen", "Không chiếu được màn hình"],
        failed: ["That did not work", "Không làm được"]
    })
    function t(key, a, b) {
        const text = (words[key] ?? words.failed)[vi ? 1 : 0]
        return text.replace("%1", () => a ?? "").replace("%2", () => b ?? "")
    }
    function size(n) {
        const units = ["B", "KB", "MB", "GB", "TB"]; let i = 0
        while (n >= 1000 && i < 4) { n /= 1000; i++ }
        return (n < 10 && i > 2 ? n.toFixed(1) : Math.round(n)) + " " + units[i]
    }
    function title(d) {
        if (d.kind === "phone") return d.name
        return d.volumes.length === 1 && d.volumes[0].label ? d.volumes[0].label : d.name || t(d.card ? "card" : "drive")
    }
    function note(id, text, bad) { const n = Object.assign({}, notes); if (text) n[id] = { text: text, bad: bad }; else delete n[id]; notes = n }
    function refresh() { watcher.write("\n") }

    function update(state) {
        vi = state.lang === "vi"
        if (JSON.stringify(lost) !== JSON.stringify(state.lost ?? [])) lost = state.lost ?? []
        const now = state.drives.map(d => Object.assign({ kind: "drive" }, d)).concat(state.phones.map(p => Object.assign({ kind: "phone" }, p)))
        const added = now.filter(d => !items.some(o => o.id === d.id)), removed = items.filter(o => !now.some(d => d.id === o.id))
        items = now
        if (!loaded) { loaded = true; return }               // what was already there at login is not news
        let badly = false
        for (const d of removed) {
            note(d.id, "")
            if (d.kind === "drive" && !state.leaving.includes(d.id) && d.volumes.some(v => v.mounted)) { message = { text: t("pulled", title(d)), bad: true }; badly = true }
        }
        if (added.length) { message = null; plugged(added.map(d => d.id)) }
        else if (removed.length) unplugged(badly)
    }
    function act(verb, id, device) {
        if (busy) return
        busy = verb + " " + id; note(device.id, t(verb === "eject" ? "writing" : "wait"), false)
        action.verb = verb; action.device = device; action.command = [helper, verb, id]; action.running = true
    }
    function finished(text) {
        const verb = action.verb, d = action.device; let r = { ok: false, code: "failed", who: [] }
        try { r = JSON.parse(text) } catch (e) {}
        busy = ""; note(d.id, "")
        if (verb === "eject" && r.ok) message = { text: t("safe", title(d)), bad: false }
        else if (!r.ok) note(d.id, r.code === "busy" ? (r.who.length ? t("inuseby", r.who.join(", ")) : t("inuse")) : t(r.code), true)
        else if (verb === "files") note(d.id, t("filehint"), false)
        done(verb, d, r.ok)
    }

    Process {
        id: watcher
        command: [root.helper, "watch"]; running: root.active; stdinEnabled: true
        stdout: SplitParser { onRead: line => { try { root.update(JSON.parse(line)) } catch (e) { console.warn("sekai-devices:", e) } } }
        onExited: if (root.active) again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: watcher.running = Qt.binding(() => root.active) }
    Process {
        id: action
        property string verb; property var device
        stdout: StdioCollector { id: said }
        onExited: root.finished(said.text)
    }
}
