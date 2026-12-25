// What each page of the care panel says: titles, tiles, charts, facts and lists, made from CareState.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    required property var hub        // CareState
    property var games: null
    property var net: null           // NetState
    property string view: ""         // "" (everything), memory, processor, graphics, battery, network, drive:PATH, program:ID
    property string place: ""        // the folder shown on the page of the system drive
    property bool everything: false  // its whole list, not only the biggest
    onPlaceChanged: everything = false
    readonly property string kind: view.split(":")[0]
    readonly property string about: view.slice(kind.length + 1)
    readonly property var now: hub.now
    readonly property var drive: kind === "drive" ? now?.drives.find(d => d.path === about) ?? null : null
    readonly property var program: kind === "program" ? hub.programs.find(p => p.id === about) ?? null : null
    readonly property var inks: ["#0A9C93", "#7A5BD0", "#D9762B"]        // checked: told apart by colour-blind eyes too
    onProgramChanged: if (kind === "program" && now && !program) view = ""     // it has ended

    readonly property var words: ({
        back: ["Back", "Quay lại"], esc: ["Esc to go back", "Esc để quay lại"], ago: ["%1 s ago", "%1 giây trước"], start: ["5 min ago", "5 phút trước"], graphics: ["Graphics card", "Card đồ họa"], network: ["Network", "Mạng"], offline: ["not connected", "chưa kết nối"],
        inuse: ["In use", "Đang dùng"], use: ["Use", "Mức dùng"], total: ["Total", "Tổng cộng"], available: ["Can still be used", "Còn dùng được"], cache: ["File cache", "Đệm file"], cachenote: ["given back when needed", "tự trả lại khi cần"], unused: ["Empty", "Trống hẳn"],
        swap: ["Moved to the drive (swap)", "Đẩy sang ổ đĩa (swap)"], waiting: ["Time spent waiting for memory", "Thời gian phải chờ RAM"], programs: ["Programs", "App"], system: ["Desktop and system", "Màn hình và hệ thống"],
        bymemory: ["Who uses memory (with swap)", "Ai đang dùng RAM (gồm swap)"], bycpu: ["Who keeps the processor busy", "Ai đang dùng CPU"], byvideo: ["Who uses the video memory", "Ai đang dùng bộ nhớ đồ họa"], rest: ["Kernel, small and short-lived programs", "Nhân hệ thống và các chương trình nhỏ"], quiet: ["Nobody right now", "Hiện chưa có ai"],
        name: ["Name", "Tên"], speed: ["Fastest core now", "Nhân nhanh nhất lúc này"], cores: ["Threads", "Từng luồng"], heat: ["Temperature", "Nhiệt độ"], fan: ["Fan", "Quạt"], load: ["Waiting line, 1 / 5 / 15 min", "Hàng chờ 1 / 5 / 15 phút"], uptime: ["Switched on for", "Đã bật được"],
        video: ["Video memory", "Bộ nhớ đồ họa"], watts: ["Power", "Điện tiêu thụ"], clock: ["Clock", "Xung nhịp"],
        charge: ["Charge now", "Điện hiện có"], full: ["When full", "Khi sạc đầy"], fresh: ["When new", "Khi còn mới"], wear: ["Health", "Độ bền"], cycles: ["Times charged", "Số lần sạc"], left: ["Time left", "Còn dùng được"], untilfull: ["Full in", "Đầy sau"], volts: ["Voltage", "Điện áp"], plugged: ["plugged in", "đang cắm sạc"], onbattery: ["on battery", "đang dùng pin"],
        wifi: ["Wi-Fi", "Wi-Fi"], card: ["Card", "Card mạng"], signal: ["Signal", "Sóng"], down: ["Download", "Tải về"], up: ["Upload", "Gửi đi"], got: ["Received since switched on", "Đã tải từ lúc bật máy"], sent: ["Sent since switched on", "Đã gửi từ lúc bật máy"],
        model: ["Drive", "Ổ"], device: ["Partition", "Phân vùng"], format: ["Format", "Định dạng"], place: ["Found at", "Nằm ở"], read: ["Reading", "Đọc"], write: ["Writing", "Ghi"], used: ["Used", "Đã dùng"], free: ["Free", "Còn trống"], away: ["This drive is not connected.", "Ổ này chưa cắm."], idle: ["This drive is connected, but not mounted.", "Ổ này đã cắm nhưng chưa được gắn."],
        home: ["Your files", "File của bạn"], look: ["Measure the big folders", "Đo các thư mục lớn"], looking: ["Measuring, about a minute…", "Đang đo, khoảng một phút…"], looknote: ["Only looks, changes nothing. You can close this panel meanwhile.", "Chỉ xem, không đổi gì. Đóng bảng này cũng được, nó vẫn đo."], inside: ["On this drive", "Trong ổ này"], state: ["State", "Tình trạng"], good: ["no errors", "tốt, không có lỗi"], wrong: ["%1 errors, copy your files off it", "%1 lỗi, nên chép dữ liệu ra"], locked: ["read only", "chỉ đọc được"], unread: ["errors cannot be read", "không đọc được số lỗi"],
        usb: ["Connection", "Kết nối"], gigabit: ["USB, %1 Gb/s", "USB, %1 Gb/s"], slow: ["USB 2, slow: try another port or cable", "USB 2, chậm: thử cổng hoặc dây khác"], box: ["USB chip", "Chip USB"], since: ["Connected for", "Đã cắm được"], files: ["Files and folders", "Số file và thư mục"], written: ["Written since mounted", "Đã ghi từ lúc gắn"], lifetime: ["Written in its whole life", "Đã ghi từ khi tạo ổ"], users: ["In use by", "Đang dùng bởi"], nobody: ["none of your programs", "không app nào của bạn"],
        unplug: ["Remove safely", "Tháo an toàn"], unplugging: ["Finishing…", "Đang tháo…"], safe: ["Done, you can pull it out", "Xong, rút ra được rồi"], unmounted: ["Unmounted, you can pull it out", "Đã tháo, rút ra được rồi"], blocked: ["Close first: %1", "Đóng trước đã: %1"], something: ["something still uses it", "còn thứ đang dùng ổ"], rights: ["Not allowed, wrong password?", "Chưa được phép, sai mật khẩu?"], cancelled: ["Cancelled, nothing changed", "Đã hủy, chưa đổi gì"], changed: ["Changed", "Đã đổi"], unchanged: ["That did not work, nothing changed", "Không làm được, chưa đổi gì"],
        permissions: ["Permissions", "Quyền"], automount: ["Mount it when plugged in", "Tự gắn khi cắm vào"], nopassword: ["Remove it without a password", "Tháo không cần mật khẩu"], permitnote: ["Only for this drive. Changing it asks for your password.", "Chỉ cho ổ này. Đổi thì sẽ hỏi mật khẩu của bạn."], failed: ["That did not work, do not pull it out yet", "Chưa tháo được, khoan rút"],
        open: ["Open", "Mở"], again: ["Measure again", "Đo lại"], others: ["Smaller files and folders", "File và thư mục nhỏ hơn"], file: ["file", "file"], where: ["Folder", "Thư mục"], more: ["%1 more", "Còn %1 mục nữa"],
        memory: ["Memory", "RAM"], processor: ["Processor", "CPU"], disk: ["Drive, reading / writing", "Ổ đĩa, đọc / ghi"], age: ["Open for", "Đã mở được"], parts: ["Parts", "Số tiến trình"], biggest: ["What it is made of", "Bên trong gồm"], windows: ["Windows", "Cửa sổ"], go: ["Go to", "Tới đó"], space: ["workspace %1", "không gian %1"], hidden: ["hidden workspace", "không gian ẩn"],
        page: ["Web page", "Trang web"], helper: ["Helper", "Phụ trợ"], sound: ["Sound", "Âm thanh"], extensions: ["Extensions", "Tiện ích mở rộng"], extra: ["Background program", "Chương trình nền"], root: ["Part of the system", "Của hệ thống"], shell: ["Top bar and panels", "Thanh trên và các bảng"], wallpaper: ["Live wallpaper", "Hình nền động"], desktop: ["Desktop", "Màn hình làm việc"], typing: ["Vietnamese typing", "Bộ gõ tiếng Việt"]
    })
    readonly property var known: ({ qs: "shell", quickshell: "shell", mpvpaper: "wallpaper", hyprland: "desktop", kwin_wayland: "desktop", xwayland: "desktop", xorg: "desktop", fcitx5: "typing", pipewire: "sound", "pipewire-pulse": "sound", wireplumber: "sound" })
    function t(key, a) { return words[key] ? words[key][hub.vi ? 1 : 0].replace("%1", () => a ?? "") : hub.t(key, a) }
    function size(n) { return hub.size(n) }
    function rate(n) { return hub.size(n < 1000 ? 0 : n) + "/s" }
    function percent(n) { return Math.round(n) + "%" }
    function unseen(p) { return p.game ? games?.items.find(g => g.id === p.game)?.unseen ?? 0 : 0 }
    function driveName(d) { return d.path === "/" ? hub.t("drive") : d.name.toUpperCase() }
    function go(where) { hub.sure = ""; view = where; place = ""; everything = false }
    function back() { if (kind === "drive" && place) place = place.includes("/") ? place.slice(0, place.lastIndexOf("/")) : ""; else if (view) go(""); else return false; return true }

    // ---- the last five minutes, kept only while the panel is open
    property var past: ({})
    function forget() { past = ({}); if (!leaving) parted = ({}); const m = {}; if (measured["/"]) m["/"] = measured["/"]; measured = m }    // other drives come and go
    onNowChanged: {
        if (!now || !hub.looking) return
        if (now.first) return                // speeds need two looks
        const p = { memory: 100 * (1 - now.memory.available / now.memory.total), cpu: now.processor.use, gpu: now.graphics?.use ?? 0, watts: now.battery?.watts ?? 0, down: 0, up: 0 }
        for (const n of now.network) { p.down += n.down; p.up += n.up }
        for (const d of now.drives) { p["read:" + d.path] = d.read; p["write:" + d.path] = d.write }
        for (const g of now.programs) { p["size:" + g.id] = g.size; p["cpu:" + g.id] = g.cpu }
        const next = {}
        for (const k in p) next[k] = (past[k] ?? []).slice(-99).concat([p[k]])
        past = next
    }
    function line(key, i, name) { return { name: name ?? "", color: inks[i], values: past[key] ?? [] } }

    // ---- the first page
    readonly property var tiles: {
        if (!now) return []
        const m = now.memory, c = now.processor, g = now.graphics, b = now.battery, heat = now.temperature, list = []
        list.push({ to: "memory", title: hub.t("memory"), value: percent(100 * hub.share), note: hub.t("free", size(m.available)) + (hub.tight ? ", " + hub.t("tight") : ""), fill: hub.share, warn: hub.tight })
        list.push({ to: "processor", title: hub.t("heat"), value: percent(c.use), note: heat ? heat + " °C, " + hub.t(heat >= 90 ? "toohot" : heat >= 70 ? "warm" : "cool") : "", fill: c.use / 100, warn: heat >= 90 })
        if (g) list.push({ to: "graphics", title: t("graphics"), value: percent(g.use), note: g.temperature + " °C · " + size(g.used) + " / " + size(g.total), fill: g.use / 100, warn: g.temperature >= 87 })
        for (const d of now.drives) {
            const low = d.here && d.free < d.total * 0.08
            list.push({ to: "drive:" + d.path, title: driveName(d), value: d.here ? size(d.free) : "–", note: !d.here ? hub.t(d.plugged ? "idle" : "away") : low ? hub.t("little") : hub.t("of", size(d.total)), fill: d.here && d.total > 0 ? 1 - d.free / d.total : -1, warn: low, dim: !d.here })
        }
        if (b) list.push({ to: "battery", title: hub.t("power"), value: b.percent + "%", note: [b.charging ? hub.t("charging") : b.left > 0 ? hub.time(b.left) : "", b.health > 0 ? hub.t("health", b.health + "%") : ""].filter(x => x).join(", "), fill: b.percent / 100, warn: !b.charging && b.percent < 15 })
        const down = now.network.reduce((a, n) => a + n.down, 0), up = now.network.reduce((a, n) => a + n.up, 0)
        list.push({ to: "network", title: t("network"), value: now.network.length ? "↓ " + rate(down) : "–", note: now.network.length ? "↑ " + rate(up) : t("offline"), fill: -1, warn: false, dim: !now.network.length })
        return list
    }

    // ---- the other pages
    readonly property string title: kind === "program" ? (program ? hub.name(program) : "") : kind === "drive" ? (drive ? driveName(drive) : "") : kind === "processor" ? hub.t("heat") : kind === "battery" ? hub.t("power") : kind ? t(kind) : hub.t("title")
    readonly property var charts: {
        const whole = v => percent(v)
        switch (kind) {
        case "memory": return [{ title: t("inuse"), most: 100, show: whole, series: [line("memory", 0)] }]
        case "processor": return [{ title: t("use"), most: 100, show: whole, series: [line("cpu", 0)] }]
        case "graphics": return [{ title: t("use"), most: 100, show: whole, series: [line("gpu", 0)] }]
        case "battery": return !(past.watts ?? []).some(w => w > 0) ? [] : [{ title: t("watts"), most: 0, show: v => v.toFixed(1) + " W", series: [line("watts", 0)] }]
        case "network": return [{ title: t("network"), most: 0, show: rate, series: [line("down", 0, t("down")), line("up", 1, t("up"))] }, { title: net.t("delay"), most: 0, show: v => net.ms(v), series: [{ name: net.t("away"), color: inks[0], values: net.away }].concat(net.router.some(v => v !== null) ? [{ name: net.t("router"), color: inks[1], values: net.router }] : []) }]
        case "drive": return drive?.here ? [{ title: t("disk"), most: 0, show: rate, series: [line("read:" + about, 0, t("read")), line("write:" + about, 1, t("write"))] }] : []
        case "program": return [{ title: t("memory"), most: 0, show: size, series: [line("size:" + about, 0)] }, { title: t("processor"), most: 0, show: v => v.toFixed(1) + "%", series: [line("cpu:" + about, 0)] }]
        }
        return []
    }
    readonly property var stack: {
        if (kind !== "memory" || !now) return []
        const m = now.memory, own = hub.programs.reduce((a, p) => a + p.size - p.swapped, 0), rest = Math.max(0, m.total - m.free - m.cache - own)
        return [{ name: t("programs"), size: own, color: inks[0] }, { name: t("system"), size: rest, color: inks[1] }, { name: t("cache"), size: m.cache, color: inks[2] }, { name: t("unused"), size: m.free, color: "#DCDFEF" }]
    }
    readonly property var cores: kind === "processor" ? now?.processor.cores ?? [] : []
    readonly property var facts: {
        if (!now) return []
        const f = [], add = (k, v) => { if (v !== "" && v !== undefined && v !== null) f.push({ name: t(k), value: String(v) }) }
        const m = now.memory, c = now.processor, g = now.graphics, b = now.battery, d = drive, p = program
        if (kind === "memory") {
            add("total", size(m.total)); add("available", size(m.available)); add("cache", size(m.cache) + ", " + t("cachenote")); add("swap", size(m.swapped) + " / " + size(m.swap)); add("waiting", m.waiting.toFixed(1) + "%")
        } else if (kind === "processor") {
            add("name", c.name.replace(/ with .*/, "")); add("heat", now.temperature ? now.temperature + " °C" : ""); add("speed", (c.mhz / 1000).toFixed(1) + " GHz"); add("fan", c.fans.map(n => n + " rpm").join(", ")); add("load", c.load.map(n => n.toFixed(1)).join(" / ")); add("uptime", hub.time(c.uptime))
        } else if (kind === "graphics" && g) {
            add("name", g.name); add("video", size(g.used) + " / " + size(g.total)); add("heat", g.temperature + " °C"); add("watts", g.watts + " W"); add("clock", g.mhz + " MHz")
        } else if (kind === "battery" && b) {
            add("state", t(b.charging ? "plugged" : "onbattery")); if (b.left > 0) add(b.charging ? "untilfull" : "left", hub.time(b.left)); add("wear", b.health ? b.health + "%" : ""); add("cycles", b.cycles || "")
            add("charge", b.now + " Wh"); add("full", b.full + " Wh"); add("fresh", b.new + " Wh"); add("watts", b.watts + " W"); add("volts", b.volts + " V")
        } else if (kind === "network") {
            for (const n of now.network) { add("wifi", n.wifi); add("card", n.name); add("signal", n.wifi ? n.signal + "%" : ""); add("got", size(n.got)); add("sent", size(n.sent)) }
        } else if (kind === "drive" && d?.here) {
            add("free", size(d.free) + " / " + size(d.total)); add("used", percent(100 * (1 - d.free / d.total)))
            add("state", (d.locked ? t("locked") + ", " : "") + (d.errors > 0 ? t("wrong", d.errors) : t(d.errors === 0 ? "good" : "unread"))); add("heat", d.heat ? d.heat + " °C" : "")
            if (d.usb) { add("usb", d.usb < 1000 ? t("slow") : t("gigabit", d.usb / 1000)); add("since", d.since >= 0 ? hub.time(d.since) : ""); add("users", [...new Set(d.users.map(user))].join(", ") || t("nobody")) }
            add("files", d.files > 0 ? d.files.toLocaleString(Qt.locale(hub.vi ? "vi_VN" : "en_US"), "f", 0) : ""); add("written", d.written ? size(d.written) : ""); add("lifetime", d.lifetime ? size(d.lifetime) : "")
            add("model", [d.kindOf, d.model].filter(x => x).join(" ")); add("box", d.box); add("device", d.device + (d.kind ? ", " + d.kind : "")); add("place", d.path)
        } else if (kind === "program" && p) {
            add("memory", size(p.size)); add("swap", size(p.swapped)); add("processor", p.cpu.toFixed(1) + "%"); add("video", p.video ? size(p.video) : ""); add("disk", rate(p.read) + " / " + rate(p.write)); add("age", hub.time(p.age)); add("parts", p.count)
            if (unseen(p) >= 600) f.push({ name: hub.t("unseen", ""), value: hub.time(unseen(p)) })
        }
        return f
    }
    function user(u) { const p = u.program ? hub.programs.find(p => p.id === u.program) : null; return p ? hub.name(p) : known[u.name] ? t(known[u.name]) : u.name }
    function others(key) {           // programs without a window; parts of the same thing are one line
        const found = {}
        for (const o of now.others) {
            const k = known[o.name], name = k ? t(k) : o.name, r = found[name] ?? { name: name, note: t(o.mine ? "extra" : "root").toLowerCase(), n: 0, to: "", icon: "", names: [] }
            found[name] = r; r.n += o[key]; if (k && !r.names.includes(o.name)) r.names.push(o.name)
        }
        return Object.values(found).map(r => Object.assign(r, { note: r.names.length ? r.names.join(", ") : r.note }))
    }
    function ranked(key, show, least) {
        const all = hub.programs.map(p => ({ name: hub.name(p), note: "", n: p[key], to: "program:" + p.id, icon: hub.icon(p) })).concat(others(key))
        if (key === "cpu") all.push({ name: t("rest"), note: "", n: now.processor.use - all.reduce((a, r) => a + r.n, 0), to: "", icon: "" })
        const list = all.filter(r => r.n >= least).sort((a, b) => b.n - a.n).slice(0, 10), most = Math.max(list[0]?.n ?? 1, 1e-9)
        return list.map(r => Object.assign(r, { value: show(r.n), fill: r.n / most }))
    }
    readonly property string heading: ({ memory: t("bymemory"), processor: t("bycpu"), graphics: t("byvideo"), program: t("biggest"), drive: drive?.here ? t(about === "/" ? "home" : "inside") + (place ? " / " + place : "") : "" })[kind] ?? ""
    readonly property var rows: {
        if (!now) return []
        if (kind === "memory") return ranked("size", size, 1e7)
        if (kind === "processor") return ranked("cpu", n => n.toFixed(1) + "%", 0.1)
        if (kind === "graphics") return ranked("video", size, 1e6)
        if (kind === "program" && program) {
            const most = Math.max(1, program.parts[0]?.size ?? 1)
            return program.parts.map(p => ({ name: p.role ? t(p.role) : p.name, note: (p.role ? p.name + ", " : "") + p.pid + (p.cpu >= 0.1 ? " · CPU " + p.cpu.toFixed(1) + "%" : ""), value: size(p.size), fill: p.size / most, to: "", icon: "" }))
        }
        if (kind === "drive" && folders) {
            const all = folders.folders, depth = place ? place.split("/").length : 0, whole = place ? all[place] ?? 0 : folders.all
            const list = Object.keys(all).filter(k => k.split("/").length === depth + 1 && (!place || k.startsWith(place + "/"))).map(k => ({ name: k.slice(place ? place.length + 1 : 0), folder: k, n: all[k], file: folders.files.includes(k), deeper: Object.keys(all).some(x => x.startsWith(k + "/")) })).sort((a, b) => b.n - a.n)
            const rest = whole - list.reduce((a, r) => a + r.n, 0), most = Math.max(1, list[0]?.n ?? 1, rest)
            const many = everything || list.length <= 13 ? list.length : 12, hidden = list.slice(many)
            const tail = hidden.length ? [{ name: t("more", hidden.length), folder: "", n: hidden.reduce((a, r) => a + r.n, 0), deeper: false, unfold: true }] : []
            if (rest > 1e6) tail.push({ name: t("others"), folder: "", n: rest, deeper: false })
            return list.slice(0, many).concat(tail).map(r => Object.assign(r, { note: "", value: size(r.n), fill: r.n / most, to: "", icon: "" }))
        }
        return []
    }
    function press(r) { if (r.to) go(r.to); else if (r.deeper) place = r.folder; else if (r.unfold) everything = true }
    function show(r) { if (folders) Quickshell.execDetached(["xdg-open", folders.home + "/" + (r.file ? r.folder.split("/").slice(0, -1).join("/") : r.folder)]) }     // a file: the folder it is in
    function goTo(w) { if (/^0x[0-9a-f]+$/.test(w.address)) Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + w.address + "\" })"]) }

    // ---- pulling a USB drive out
    property string leaving: ""      // the drive being removed
    property bool asking: false      // the desktop is asking for the password: the panel steps aside
    property var parted: ({})        // drive -> { text, bad }
    function unplug() {
        if (leaving || changer.running || !drive?.here || !drive.usb) return
        leaving = about; tell(about, t("unplugging"), false); remover.command = [hub.helper, "unplug", about]; remover.running = true
    }
    function allow(what, on) {
        if (leaving || changer.running || !drive?.here) return
        tell(about, "", false); asking = true; changer.where = about; changer.command = [hub.helper, "allow", about, what, on ? "on" : "off"]; changer.running = true
    }
    function tell(path, text, bad) { const p = Object.assign({}, parted); p[path] = { text: text, bad: bad }; parted = p }
    Process {
        id: remover
        stdout: StdioCollector { id: removed }
        onExited: {
            let r = { ok: false, code: "failed" }
            try { r = JSON.parse(removed.text) } catch (e) {}
            if (r.code === "rights" && !root.asking) { root.asking = true; again.start(); return }       // try once more, with the password
            root.asking = false
            const who = [...new Set((r.users ?? []).map(n => root.user({ program: "", name: n })))].join(", ")
            root.tell(root.leaving, root.t(r.code === "used" ? "blocked" : ["safe", "unmounted", "rights", "cancelled"].includes(r.code) ? r.code : "failed", who || root.t("something")), !r.ok); root.leaving = ""
        }
    }
    Timer { id: again; interval: 50; onTriggered: { remover.command = [root.hub.helper, "unplug", root.leaving, "ask"]; remover.running = true } }
    Process {
        id: changer
        property string where: ""
        stdout: StdioCollector { id: changed }
        onExited: {
            let r = { ok: false, code: "failed" }
            try { r = JSON.parse(changed.text) } catch (e) {}
            root.asking = false; root.tell(where, root.t(r.ok ? "changed" : r.code === "cancelled" ? "cancelled" : "unchanged"), !r.ok)
        }
    }

    // ---- big folders: only when asked, and it goes on when the panel is closed
    // (a plugged-in SSD is quick, so its page measures by itself)
    property var measured: ({})                                      // drive -> what was found
    readonly property var folders: measured[about] ?? null
    readonly property bool measuring: walker.running && walker.where === about
    property string next: ""
    function walk() { place = ""; if (walker.running) { if (walker.where !== about) next = about; return } walker.where = about; walker.running = true }
    onDriveChanged: if (drive?.here && drive.usb && drive.kindOf === "SSD" && !folders && !walker.running && walker.failed !== about) walk()
    Process {
        id: walker
        property string where: ""
        property string failed: ""
        command: [root.hub.helper, "folders"].concat(where === "/" ? [] : [where])
        stdout: StdioCollector { id: walked }
        onExited: {
            let r = null
            try { r = JSON.parse(walked.text) } catch (e) { console.warn("sekai-care:", e) }
            failed = r?.folders ? "" : where
            if (r?.folders) { const m = Object.assign({}, root.measured); m[where] = r; root.measured = m }
            if (root.next) { const n = root.next; root.next = ""; if (root.about === n) root.walk() }
        }
    }
}
