// Panel for USB drives, memory cards and phones. All the work is done by ~/.local/bin/sekai-devices.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    readonly property string helper: Quickshell.env("SEKAI_DEVICES") || Quickshell.env("HOME") + "/.local/bin/sekai-devices"
    readonly property string sound: Quickshell.env("HOME") + "/.local/bin/sekai-sound"
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"

    property bool loaded: false
    property bool vi: false
    property bool hovered: false     // the pointer is on the panel: do not hide it
    property var items: []           // drives, then phones
    property bool panel: false       // opened with the shortcut: shows everything until closed
    property var fresh: []           // just plugged in: shown for a while
    property var notes: ({})         // device id -> { text, bad }
    property var leaving: ({})       // drives being ejected, so their going away is no surprise
    property string busy: ""         // "verb id" while an action runs
    property var message: null       // { text, bad } about a device that is gone
    readonly property var shown: panel ? items : items.filter(d => fresh.includes(d.id))
    readonly property bool visible: panel || ((shown.length > 0 || message !== null) && !(ToplevelManager.activeToplevel?.fullscreen ?? false))

    readonly property var words: ({
        open: ["Open", "Mở"], eject: ["Safely remove", "Tháo an toàn"], files: ["Files", "Xem file"], mirror: ["Mirror screen", "Chiếu màn hình"],
        title: ["Devices", "Thiết bị"], none: ["Nothing is plugged in", "Chưa cắm thiết bị nào"], drive: ["USB drive", "Ổ USB"], card: ["Memory card", "Thẻ nhớ"],
        free: ["%1 free of %2", "Còn trống %1 / %2"], locked: ["%1, encrypted", "%1, đã mã hóa"], blank: ["No readable files on it", "Không có phân vùng đọc được"],
        phone: ["Phone", "Điện thoại"], isfixed: ["Always connected, so it cannot be removed here", "Ổ gắn cố định, không tháo ở đây"],
        wait: ["Working…", "Đang làm…"], writing: ["Writing the last data, do not unplug yet…", "Đang ghi nốt dữ liệu, khoan rút…"],
        safe: ["%1: safe to unplug now", "%1: rút được rồi"], pulled: ["%1 was unplugged without being removed safely. Check the files you copied last.", "%1 bị rút khi chưa tháo an toàn. Hãy kiểm tra lại các file vừa chép."],
        inuse: ["Not removed: still in use", "Chưa tháo được: đang có chương trình dùng"], inuseby: ["Not removed: in use by %1", "Chưa tháo được: %1 đang dùng"],
        gone: ["It is no longer there", "Thiết bị không còn ở đó"], fixed: ["This drive is always connected", "Ổ này gắn cố định"], mountfail: ["Could not open this drive", "Không mở được ổ này"],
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
    function play(name) { Quickshell.execDetached([sound, "play", name]) }
    function note(id, text, bad) { const n = Object.assign({}, notes); if (text) n[id] = { text: text, bad: bad }; else delete n[id]; notes = n }
    function linger(ms) { hide.interval = ms; hide.restart() }
    function dismiss() { panel = false; fresh = []; message = null; hide.stop() }

    function update(state) {
        vi = state.lang === "vi"
        const now = state.drives.map(d => Object.assign({ kind: "drive" }, d)).concat(state.phones.map(p => Object.assign({ kind: "phone" }, p)))
        const added = now.filter(d => !items.some(o => o.id === d.id)), removed = items.filter(o => !now.some(d => d.id === o.id))
        items = now
        if (!loaded) { loaded = true; return }               // what was already there at login is not news
        fresh = fresh.filter(id => now.some(d => d.id === id)).concat(added.map(d => d.id))
        for (const d of removed) {
            note(d.id, "")
            if (d.kind === "drive" && !leaving[d.id] && d.volumes.some(v => v.mounted)) { message = { text: t("pulled", title(d)), bad: true }; linger(15000) }
            delete leaving[d.id]
        }
        if (added.length) { message = null; play("device"); linger(10000) }
        else if (removed.length) play("device-off")
    }
    function act(verb, id, device) {
        if (busy) return
        busy = verb + " " + id; note(device.id, t(verb === "eject" ? "writing" : "wait"), false)
        if (verb === "eject") leaving[id] = true; else delete leaving[device.id]
        action.verb = verb; action.device = device; action.command = [helper, verb, id]; action.running = true
    }
    function finished(text) {
        const verb = action.verb, d = action.device; let r = { ok: false, code: "failed", who: [] }
        try { r = JSON.parse(text) } catch (e) {}
        busy = ""; note(d.id, "")
        if (verb === "eject" && !r.ok) delete leaving[d.id]
        if (verb === "eject" && r.ok) { message = { text: t("safe", title(d)), bad: false }; fresh = fresh.filter(i => i !== d.id); linger(8000) }
        else if (!r.ok) { note(d.id, r.code === "busy" ? (r.who.length ? t("inuseby", r.who.join(", ")) : t("inuse")) : t(r.code), true); linger(12000) }
        else if (verb === "files") { note(d.id, t("filehint"), false); linger(12000) }
        else { panel = false; linger(2500) }
    }

    Timer { id: hide; onTriggered: { if (root.visible && root.hovered || root.busy) { restart(); return } root.fresh = []; root.message = null } }
    Process {
        id: watcher
        command: [root.helper, "watch"]; running: true; stdinEnabled: true
        stdout: SplitParser { onRead: line => { try { root.update(JSON.parse(line)) } catch (e) { console.warn("sekai-devices:", e) } } }
        onExited: again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: watcher.running = true }
    Process {
        id: action
        property string verb; property var device
        stdout: StdioCollector { id: said }
        onExited: root.finished(said.text)
    }

    function toggle() { if (panel) dismiss(); else { notes = ({}); panel = true; watcher.write("\n") } }
    GlobalShortcut { appid: "sekai-tabs"; name: "devices"; onPressed: root.toggle() }
    IpcHandler {
        target: "devices"
        function toggle(): void { root.toggle() }
        function status(): string { return "visible=" + root.visible + " panel=" + root.panel + " items=" + root.items.map(d => root.title(d)).join("|") + " shown=" + root.shown.length + " message=" + (root.message?.text ?? "") }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        signal clicked()
        width: word.implicitWidth + 28; height: 32; radius: 16
        opacity: root.busy ? 0.5 : 1
        color: main ? (area.containsMouse ? "#5CF7EB" : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: root.navy }
        Text { id: word; anchors.centerIn: parent; text: pill.label; textFormat: Text.PlainText; font { pixelSize: 13; bold: true } color: root.navy }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: !root.busy; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Words: Text {
        textFormat: Text.PlainText                           // names come from the device: never treat them as markup
        color: root.navy; font.pixelSize: 13; elide: Text.ElideRight
    }

    LazyLoader {
        active: root.visible
        PanelWindow {
            anchors { bottom: true; right: true }
            margins { bottom: 24; right: 20 }
            implicitWidth: 440; implicitHeight: Math.max(1, box.height)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekai-devices"
            WlrLayershell.keyboardFocus: root.panel ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            Rectangle {
                id: box
                width: 440; height: col.height + 32
                radius: 26; color: "#F4FBFF"; border { width: 4; color: root.navy }
                focus: true
                Keys.onEscapePressed: root.dismiss()
                HoverHandler { onHoveredChanged: root.hovered = hovered }
                Component.onDestruction: root.hovered = false
                NumberAnimation on x { from: 60; to: 0; duration: 220; easing.type: Easing.OutBack }
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }

                Column {
                    id: col
                    x: 18; y: 16; width: parent.width - 36; spacing: 12
                    Item {
                        width: parent.width; height: 30
                        Rectangle {
                            width: heading.implicitWidth + 30; height: 30; radius: 15; color: root.teal; border { width: 3; color: root.navy }
                            Words { id: heading; anchors.centerIn: parent; text: root.t("title"); font { pixelSize: 14; bold: true } }
                        }
                        Rectangle {
                            anchors.right: parent.right; width: 30; height: 30; radius: 15; color: shut.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
                            Words { anchors.centerIn: parent; text: "✕"; font.bold: true }
                            MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; onClicked: root.dismiss() }
                        }
                    }
                    Rectangle {
                        visible: root.message !== null
                        width: parent.width; height: said2.height + 22; radius: 16; color: root.message?.bad ? "#FFE1E8" : "#D6FFFB"
                        Words { id: said2; x: 14; y: 11; width: parent.width - 28; wrapMode: Text.Wrap; elide: Text.ElideNone; text: (root.message?.bad ? "⚠ " : "✓ ") + (root.message?.text ?? ""); font { pixelSize: 14; bold: true } }
                    }
                    Words { visible: root.panel && root.items.length === 0; text: root.t("none"); font.pixelSize: 14 }
                    Repeater {
                        model: root.shown
                        Rectangle {
                            id: card
                            required property var modelData
                            readonly property var remark: root.notes[modelData.id] ?? null
                            width: col.width; height: inner.height + 24; radius: 18; color: "white"; border { width: 2; color: "#C9CBE0" }
                            Column {
                                id: inner
                                x: 14; y: 12; width: parent.width - 28; spacing: 9
                                Words { width: parent.width; text: root.title(card.modelData); font { pixelSize: 16; bold: true } }
                                Words { visible: card.modelData.kind === "drive" && card.modelData.volumes.length === 0; text: root.t("blank") }
                                Repeater {
                                    model: card.modelData.kind === "drive" ? card.modelData.volumes : []
                                    Item {
                                        id: vol
                                        required property var modelData
                                        width: inner.width; height: 40
                                        readonly property bool known: modelData.free !== null && modelData.free !== undefined
                                        Words {
                                            y: vol.known ? 2 : 11; width: parent.width - 100
                                            text: (card.modelData.volumes.length > 1 && vol.modelData.label ? vol.modelData.label + " · " : "")
                                                + (vol.modelData.locked ? root.t("locked", root.size(vol.modelData.size)) : vol.known ? root.t("free", root.size(vol.modelData.free), root.size(vol.modelData.size)) : root.size(vol.modelData.size))
                                        }
                                        Rectangle {
                                            visible: vol.known; y: 26; width: parent.width - 110; height: 8; radius: 4; color: "#E4E6F5"
                                            Rectangle { height: 8; radius: 4; color: root.teal; width: vol.known ? parent.width * Math.max(0.03, Math.min(1, 1 - vol.modelData.free / vol.modelData.size)) : 0 }
                                        }
                                        Pill { visible: !vol.modelData.locked; anchors.right: parent.right; y: 4; main: true; label: root.t("open"); onClicked: root.act("open", vol.modelData.id, card.modelData) }
                                    }
                                }
                                Row {
                                    spacing: 8; visible: card.modelData.kind === "phone"
                                    Pill { main: true; label: root.t("files"); onClicked: root.act("files", card.modelData.id, card.modelData) }
                                    Pill { label: root.t("mirror"); onClicked: root.act("mirror", card.modelData.id, card.modelData) }
                                }
                                Pill { visible: card.modelData.kind === "drive" && !card.modelData.fixed; label: root.t("eject"); onClicked: root.act("eject", card.modelData.id, card.modelData) }
                                Words { visible: card.modelData.fixed === true; width: parent.width; text: root.t("isfixed"); opacity: 0.7 }
                                Words { visible: card.remark !== null; width: parent.width; wrapMode: Text.Wrap; elide: Text.ElideNone; text: card.remark?.text ?? ""; color: card.remark?.bad ? "#C2255C" : root.navy; font.bold: true }
                            }
                        }
                    }
                }
            }
        }
    }
}
