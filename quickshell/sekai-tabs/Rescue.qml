// A card for a drive that was pulled out while a program used it: its folder still points at the drive that is
// gone, and plugging it in again does not help. Names who still holds it, then checks the drive and mounts it
// again. Seen by sekai-devices, done by sekai-care; the password goes to your desktop's own dialog.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    property var friend: null        // Chibi: the card sits above her
    required property var ctl        // DeviceState
    readonly property string helper: Quickshell.env("SEKAI_CARE") || Quickshell.env("HOME") + "/.local/bin/sekai-care"
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color red: "#C2255C"
    readonly property bool vi: ctl.vi

    property bool beside: false      // the device panel is open in the same corner
    readonly property var drive: ctl.lost[0] ?? null
    readonly property var subject: drive ?? (doing === "rescue" ? action.about : null)       // on its way back it is not lost any more
    property bool shown: false
    property bool hovered: false
    property var holders: null       // null until they were looked up
    property var seen: ({})          // files that were being written when it was pulled out
    property string sure: ""         // the program that would be ended by one more press
    property string stuck: ""        // the program that did not close when asked
    property string doing: ""        // "rescue", or the id of a program being closed
    property string trouble: ""
    property var result: null        // { name, check, files, count, whole, writing }
    readonly property bool visible: shown && (subject !== null || result !== null)

    readonly property var words: ({
        title: ["Pulled out too early", "Ổ bị rút ngang"], back: ["The drive is back", "Ổ đã về"],
        held: ["%1 was pulled out while in use", "%1 bị rút khi đang được dùng"],
        plug: ["Plug it in again. Leave the programs below as they are until then, or close them now.", "Hãy cắm ổ lại. Các chương trình bên dưới có thể đóng luôn bây giờ."], plugfree: ["Plug it in again, then it can be brought back here.", "Hãy cắm ổ lại, rồi gắn lại ở đây."],
        letgo: ["It is plugged in again, but these still hold on to the old connection. Close them first:", "Ổ đã cắm lại, nhưng các chương trình này còn giữ kết nối cũ. Hãy đóng trước:"],
        ready: ["It is plugged in and nothing holds it any more.", "Ổ đã cắm lại và không còn gì giữ nó."],
        looking: ["Looking who uses it…", "Đang xem chương trình nào giữ ổ…"], fix: ["Check and mount again", "Kiểm tra và gắn lại"], password: ["Your desktop will ask for your password.", "Màn hình sẽ hỏi mật khẩu của bạn."],
        working: ["Checking the drive… do not unplug it.", "Đang kiểm tra ổ… đừng rút."],
        close: ["Close", "Đóng"], closing: ["Closing…", "Đang đóng…"], force: ["Force", "Buộc đóng"], really: ["Sure?", "Chắc chứ?"],
        shell: ["a terminal is standing in this drive: type cd there", "terminal đang đứng trong ổ: gõ cd ở đó"], desktop: ["part of the desktop: log out to free it", "thuộc màn hình nền: đăng xuất mới nhả ổ"], writing: ["had %1 open for writing", "đang mở %1 để ghi"],
        lose: ["It did not close. It may be asking about unsaved work. Force loses that work.", "Chương trình chưa đóng, có thể đang hỏi lưu. Buộc đóng sẽ mất phần chưa lưu."],
        clean: ["The drive was checked: no errors found.", "Đã kiểm tra ổ: không thấy lỗi."], repaired: ["The drive was checked and its unfinished changes were tidied up.", "Đã kiểm tra ổ và dọn xong các thay đổi còn dở."], unchecked: ["The drive is mounted again.", "Ổ đã được gắn lại."],
        look: ["Written just before it was pulled out. Open these to see if they are whole:", "Các file ghi ngay trước lúc rút. Hãy mở thử xem còn nguyên không:"],
        nofiles: ["Nothing on it changed in the two minutes before.", "Không có file nào trên ổ thay đổi trong hai phút trước đó."],
        missing: ["Not on the drive any more", "Không còn trên ổ"], more: ["and %1 more", "và %1 file nữa"], partial: ["The drive is large; not all of it was searched.", "Ổ lớn nên chưa tìm hết."], open: ["Open the drive", "Mở ổ"],
        used: ["Something still uses it. Close it and try again.", "Vẫn còn chương trình dùng ổ. Hãy đóng rồi thử lại."], cancelled: ["No password was given, so nothing was done.", "Chưa nhập mật khẩu nên chưa làm gì."],
        absent: ["The drive is not plugged in.", "Ổ chưa được cắm."], mountfail: ["It could not be mounted again: the check may have found damage it will not repair by itself. Your files may well still be there. Do not format the drive; find out how to repair it first.", "Không gắn lại được: có thể ổ có lỗi mà bước kiểm tra không tự sửa. File của bạn có thể vẫn còn. Đừng format ổ, hãy hỏi cách sửa trước."],
        failed: ["That did not work.", "Không làm được."]
    })
    function t(key, a) { return (words[key] ?? words.failed)[vi ? 1 : 0].replace("%1", () => a ?? "") }
    function dismiss() { shown = false; result = null; trouble = "" }
    function short_(path) { return path.split("/").pop() }

    // a drive nobody uses lets go by itself within a moment: only a drive that stays stuck is news
    Timer { id: patience; interval: 2500; onTriggered: if (root.drive) { root.shown = true; root.play("device-off") } }
    onDriveChanged: {
        if (drive && result && doing === "") { result = null; shown = false; trouble = "" }      // pulled out once more: the old story is over
        if (drive && !shown && !result) { if (!patience.running) patience.start() }
        else if (!drive) { patience.stop(); holders = null; seen = ({}); stuck = ""; sure = ""; if (doing !== "rescue") { trouble = ""; if (!result) shown = false } }
    }
    function play(name) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/sekai-sound", "play", name]) }
    function toggle() { if (visible) dismiss(); else if (drive) shown = true }

    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: root.visible && root.drive !== null && root.doing === ""; onTriggered: if (!looker.running) looker.running = true }
    Process {
        id: looker
        command: [root.helper, "holders", root.drive?.path ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = null; try { list = JSON.parse(text).holders } catch (e) {}
                if (!list || !root.drive) return
                if (JSON.stringify(list) !== JSON.stringify(root.holders)) root.holders = list
                const s = Object.assign({}, root.seen); for (const h of list) for (const f of h.writing) s[f] = true
                root.seen = s
            }
        }
    }
    function release(h) {
        if (doing) return
        const force = stuck === h.id
        if (force && sure !== h.id) { sure = h.id; calm.restart(); return }
        sure = ""; doing = h.id; trouble = ""; action.what = h.id; action.command = [helper, "release", drive.path, h.id].concat(force ? ["force"] : []); action.running = true
    }
    Timer { id: calm; interval: 4000; onTriggered: root.sure = "" }
    function rescue() {
        if (doing || !drive) return
        doing = "rescue"; trouble = ""; action.what = "rescue"; action.about = drive; action.command = [helper, "rescue", drive.path].concat([String(drive.since ?? 0)], Object.keys(seen)); action.running = true
    }
    Process {
        id: action
        property string what; property var about
        stdout: StdioCollector { id: said }
        onExited: {
            let r = { ok: false, code: "failed" }; try { r = JSON.parse(said.text) } catch (e) {}
            root.doing = ""
            if (what !== "rescue") { if (r.ok || r.code === "gone") root.stuck = ""; else { root.stuck = what; root.trouble = root.t(r.code === "open" ? "lose" : "failed") } return }
            if (!r.ok) {
                if (r.code === "mountfail") root.result = { name: about.name, bad: true }      // it is not lost any more, but not back either
                root.trouble = root.t(r.code === "unknown" ? "failed" : r.code); if (!root.drive && r.code === "unknown") root.dismiss()
                return
            }
            r.name = about.name; r.path = about.path; root.result = r; root.seen = ({}); root.play("device")
        }
    }

    IpcHandler {
        target: "rescue"
        function toggle(): void { root.toggle() }
        function status(): string { return "visible=" + root.visible + " drive=" + JSON.stringify(root.drive) + " holders=" + JSON.stringify(root.holders) + " doing=" + root.doing + " trouble=" + root.trouble + " result=" + JSON.stringify(root.result) }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        width: name.implicitWidth + 30; height: 32; radius: 16; opacity: enabled ? 1 : 0.45
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : area.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
        Text { id: name; anchors.centerIn: parent; textFormat: Text.PlainText; text: pill.label; color: root.navy; font { pixelSize: 13; bold: true } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Words: Text { width: parent?.width ?? 0; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: root.navy; font.pixelSize: 13 }

    LazyLoader {
        active: root.visible
        PanelWindow {
            anchors { bottom: true; right: true }
            margins { right: root.beside ? 476 : 20; bottom: root.friend?.visible ? 210 : 24 }
            implicitWidth: 440; implicitHeight: Math.max(1, box.height)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top                    // a game that fills the screen is not disturbed
            WlrLayershell.namespace: "sekai-rescue"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                id: box
                width: 440; height: body.y + body.height + 18
                radius: 26; color: "#F4FBFF"; border { width: 4; color: root.navy }
                NumberAnimation on x { from: 60; to: 0; duration: 220; easing.type: Easing.OutBack }
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }

                Rectangle {
                    x: 18; y: 16; width: heading.implicitWidth + 30; height: 30; radius: 15; color: root.result && !root.result.bad ? root.teal : "#FFE1E8"; border { width: 3; color: root.navy }
                    Text { id: heading; anchors.centerIn: parent; text: root.t(root.result && !root.result.bad ? "back" : "title"); font { pixelSize: 14; bold: true } color: root.navy }
                }
                Rectangle {
                    x: parent.width - 48; y: 16; width: 30; height: 30; radius: 15; color: shut.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
                    Text { anchors.centerIn: parent; text: "✕"; font { pixelSize: 13; bold: true } color: root.navy }
                    MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; onClicked: root.dismiss() }
                }

                Column {         // stuck
                    id: body
                    x: 22; y: 58; width: parent.width - 44; spacing: 10
                    readonly property bool stuck: root.result === null
                    readonly property bool plugged: !!root.subject?.device
                    readonly property bool free: root.holders !== null && root.holders.length === 0

                    Words { visible: body.stuck; text: root.t("held", root.subject?.name); font { pixelSize: 16; bold: true } }
                    Words {
                        visible: body.stuck
                        text: root.doing === "rescue" ? root.t("working") : root.holders === null ? root.t("looking") : !body.plugged ? root.t(body.free ? "plugfree" : "plug") : root.t(body.free ? "ready" : "letgo")
                    }
                    Repeater {
                        model: body.stuck ? (root.holders ?? []).slice(0, 6) : []
                        Rectangle {
                            id: row
                            required property var modelData
                            readonly property bool ours: modelData.kind === "app" || modelData.kind === "work"
                            width: body.width; height: Math.max(48, about.height + 18); radius: 16; color: "white"; border { width: 2; color: "#C9CBE0" }
                            Column {
                                id: about
                                x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28 - (row.ours ? end.width + 10 : 0); spacing: 1
                                Words { text: row.modelData.name; wrapMode: Text.NoWrap; elide: Text.ElideRight; font { pixelSize: 14; bold: true } }
                                Words { visible: !row.ours; text: visible ? root.t(row.modelData.kind) : ""; font.pixelSize: 12 }
                                Words { visible: row.modelData.writing.length > 0; text: visible ? root.t("writing", root.short_(row.modelData.writing[0])) : ""; color: root.red; font.pixelSize: 12 }
                            }
                            Pill {
                                id: end
                                visible: row.ours; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                enabled: root.doing === ""; warn: root.stuck === row.modelData.id
                                label: root.doing === row.modelData.id ? root.t("closing") : root.sure === row.modelData.id ? root.t("really") : root.t(warn ? "force" : "close")
                                onClicked: root.release(row.modelData)
                            }
                        }
                    }
                    Words { visible: body.stuck && (root.holders?.length ?? 0) > 6; text: root.t("more", (root.holders?.length ?? 0) - 6) }
                    Words { visible: !body.stuck; text: body.r?.name ?? ""; font { pixelSize: 16; bold: true } }
                    Words { visible: root.trouble !== ""; text: root.trouble; color: root.red; font.bold: true }
                    Pill { visible: body.stuck && body.plugged && body.free; enabled: root.doing === ""; main: true; height: 38; radius: 19; label: root.t("fix"); onClicked: root.rescue() }
                    Words { visible: body.stuck && body.plugged && body.free; text: root.t("password"); opacity: 0.8; font.pixelSize: 12 }

                    // back again
                    readonly property var r: root.result
                    readonly property bool fine: r !== null && !r.bad
                    Words { visible: body.fine; text: root.t(body.r?.check || "unchecked") }
                    Words { visible: (body.r?.missing?.length ?? 0) > 0; text: root.t("missing") + ":"; color: root.red; font.bold: true }
                    Words { visible: (body.r?.missing?.length ?? 0) > 0; text: (body.r?.missing ?? []).slice(0, 5).join("\n"); color: root.red; wrapMode: Text.NoWrap; elide: Text.ElideMiddle }
                    Words { visible: body.fine && !!body.r?.since; text: root.t((body.r?.count ?? 0) ? "look" : "nofiles") }
                    Rectangle {
                        visible: (body.r?.count ?? 0) > 0; width: parent.width; height: names.height + 20; radius: 16; color: "white"; border { width: 2; color: "#C9CBE0" }
                        Column {
                            id: names
                            x: 14; y: 10; width: parent.width - 28; spacing: 4
                            Repeater {
                                model: (body.r?.files ?? []).slice(0, 7)
                                Item {
                                    required property var modelData
                                    width: names.width; height: 18
                                    Words { width: parent.width - big.width - 12; text: parent.modelData.name; wrapMode: Text.NoWrap; elide: Text.ElideMiddle }
                                    Text { id: big; anchors.right: parent.right; text: root.ctl.size(parent.modelData.size); color: parent.modelData.size ? root.navy : root.red; font { pixelSize: 13; bold: true } }
                                }
                            }
                            Words { visible: (body.r?.count ?? 0) > 7; text: root.t("more", (body.r?.count ?? 0) - 7); opacity: 0.8 }
                        }
                    }
                    Words { visible: body.fine && !!body.r?.since && !body.r?.whole; text: root.t("partial"); opacity: 0.8; font.pixelSize: 12 }
                    Pill { visible: body.fine; label: root.t("open"); main: true; onClicked: { Quickshell.execDetached(["xdg-open", body.r.path]); root.dismiss() } }
                }
            }
        }
    }
}
