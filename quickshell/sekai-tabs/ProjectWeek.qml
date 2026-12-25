// A week, or any other days: commits in each project and time played on each day, and a list to paste into a
// report. All the counting is done by "sekai-projects week".
import QtQuick
import Quickshell.Io

Item {
    id: root
    required property var hub        // ProjectState
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color bad: "#C2255C"
    readonly property color line: "#C9CBE0"
    readonly property bool vi: hub.vi

    // days are kept at noon, so that no change of the clock can move them
    property date from: monday(new Date())
    property date to: add(from, 6)
    property var found: null         // what the helper said
    property bool failed: false
    property var without: ({})       // projects left out of the report, by path
    property string copied: ""       // "", copying, copied, failure

    readonly property var projects: found?.projects ?? []
    readonly property var picked: projects.filter(p => !without[p.path])
    readonly property int count: found ? Math.round((parse(found.to) - parse(found.from)) / 864e5) + 1 : 7
    readonly property int step: count <= 14 ? 1 : count <= 98 ? 7 : 28       // days in one column
    readonly property int columns: Math.ceil(count / step)
    readonly property int cell: Math.min(46, Math.floor(364 / columns))

    readonly property var words: ({
        thisweek: ["This week", "Tuần này"], lastweek: ["Last week", "Tuần trước"], month: ["This month", "Tháng này"], from: ["From", "Từ"], to: ["to", "đến"], commits: ["Commits", "Commit"], games: ["Games", "Chơi game"], total: ["Total", "Tổng"], none: ["No commits of yours on these days", "Không có commit nào của bạn trong những ngày này"],
        report: ["For a report", "Để viết báo cáo"], copy: ["Copy report", "Chép báo cáo"], copied: ["Copied", "Đã chép"], copying: ["Copying…", "Đang chép…"], failure: ["That did not work", "Không làm được"], nothing: ["Choose a project on the left", "Chọn dự án ở bên trái"], unread: ["Git could not read: %1", "Git không đọc được: %1"],
        since: ["Counted by day since %1.", "Đếm theo ngày từ %1."], before: ["Before that: %1 in all.", "Trước đó: tổng cộng %1."], notyet: ["Counting by day starts with the next game. So far: %1 in all.", "Từ lần chơi tới sẽ đếm theo ngày. Đến giờ: tổng cộng %1."], looking: ["Looking…", "Đang xem…"],
        hint: ["← → for other days, untick a project to leave it out of the report, Esc to go back", "← → để xem ngày khác, bỏ tick để không đưa dự án vào báo cáo, Esc để quay lại"]
    })
    function t(key, a) { return words[key][vi ? 1 : 0].replace("%1", () => a ?? "") }
    function add(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n, 12) }
    function monday(d) { return add(d, -((d.getDay() + 6) % 7)) }
    function iso(d) { return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0") }
    function parse(s) { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d, 12) }
    readonly property var months: "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split(" ")
    function day(d) { return vi ? d.getDate() + "/" + (d.getMonth() + 1) : d.getDate() + " " + months[d.getMonth()] }
    function long(d) { return vi ? day(d) + "/" + d.getFullYear() : day(d) + " " + d.getFullYear() }
    function weekday(d) { return (vi ? ["CN", "T2", "T3", "T4", "T5", "T6", "T7"] : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"])[d.getDay()] }
    function time(s) { const m = Math.round(s / 60), h = Math.floor(m / 60); return h ? h + "h" + (m % 60 ? String(m % 60).padStart(2, "0") : "") : m + (vi ? "p" : "m") }
    function grouped(days) { const out = Array(columns).fill(0); days.forEach((n, i) => out[Math.floor(i / step)] += n); return out }
    function sums(list) { const out = Array(columns).fill(0); for (const p of list) grouped(p.days).forEach((n, i) => out[i] += n); return out }

    function show(a, b) {
        if (b < a) b = a
        if ((b - a) / 864e5 > 390) return
        from = a; to = b; copied = ""; wait.restart()
    }
    function turn(way) {             // the days before or after, as many as now
        const n = Math.round((to - from) / 864e5) + 1
        show(add(from, way * n), add(to, way * n))
    }
    function toggle(p) { const w = Object.assign({}, without); if (w[p.path]) delete w[p.path]; else w[p.path] = true; without = w; copied = "" }
    // only this one; again: all of them
    function only(p) { const alone = picked.length === 1 && picked[0].path === p.path, w = {}; if (!alone) for (const o of projects) if (o.path !== p.path) w[o.path] = true; without = w; copied = "" }
    function copy() {
        if (copied === "copying" || !picked.length || wait.running || looker.running) return
        copied = "copying"; copier.command = [hub.helper, "copy", found.from, found.to].concat(picked.map(p => p.path)); copier.running = true
    }

    onVisibleChanged: if (visible) wait.restart()
    Timer { id: wait; interval: 150; onTriggered: { if (looker.running) { restart(); return } looker.command = [root.hub.helper, "week", root.iso(root.from), root.iso(root.to)]; looker.running = true } }
    Process {
        id: looker
        stdout: StdioCollector { id: seen }
        onExited: { try { root.found = JSON.parse(seen.text); root.failed = false } catch (e) { root.failed = true } }
    }
    Process {
        id: copier
        stdout: StdioCollector { id: answer }
        onExited: { let ok = false; try { ok = JSON.parse(answer.text).ok } catch (e) {} root.copied = ok ? "copied" : "failure" }
    }

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool on: true
        signal clicked()
        height: 30; width: name.implicitWidth + 24; radius: 15; opacity: on ? 1 : 0.45
        color: main ? (area.containsMouse && on ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse && on ? "#E4E6F5" : "white")
        border { width: 2; color: root.navy }
        Words { id: name; anchors.centerIn: parent; text: pill.label; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pill.on) pill.clicked() }
    }
    // one day, with an arrow on each side; hold an arrow down to go on
    component Arrow: Rectangle {
        id: arrow
        property int way
        signal moved(int days)
        width: 24; height: 30; radius: 10; color: press.containsMouse ? "#E4E6F5" : "transparent"
        Words { anchors.centerIn: parent; text: arrow.way < 0 ? "‹" : "›"; font { pixelSize: 18; bold: true } }
        MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: arrow.moved(arrow.way); onPressedChanged: again.interval = 400 }
        Timer { id: again; interval: 400; repeat: true; running: press.pressed; onTriggered: { interval = 110; arrow.moved(arrow.way) } }
    }
    component Day: Row {
        id: pick
        property date value
        signal moved(int days)
        spacing: 2
        Arrow { way: -1; onMoved: n => pick.moved(n) }
        Words { width: 92; height: 30; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.long(pick.value); font.bold: true }
        Arrow { way: 1; onMoved: n => pick.moved(n) }
    }
    // a name, a number for each column, and the sum
    component Line: Item {
        id: strip
        property string name
        property var values: []
        property var tints: ["#E3FBF9", "#55DDD2"]       // for the smallest and the largest number
        property real most: 1
        property var show: v => v
        property var sum: ""
        property bool plain: false   // the sums at the bottom
        property int inset: 0
        width: parent.width; height: 32
        Words { x: strip.inset; width: 206 - strip.inset; anchors.verticalCenter: parent.verticalCenter; text: strip.name; font.bold: !strip.plain; opacity: strip.plain ? 0.75 : 1 }
        Repeater {
            model: root.columns
            Rectangle {
                id: box
                required property int index
                readonly property real value: strip.values[index] ?? 0
                readonly property real part: strip.most > 1 ? Math.min(1, (value - 1) / (strip.most - 1)) : 0
                x: 210 + index * root.cell; y: 1; width: root.cell - 3; height: 29; radius: 6
                color: strip.plain ? "transparent" : value ? Qt.tint(strip.tints[0], Qt.alpha(strip.tints[1], part)) : "#F3F4FA"
                Words { anchors.centerIn: parent; text: box.value ? strip.show(box.value) : ""; font { pixelSize: root.cell < 40 ? 10 : 12; bold: !strip.plain } opacity: strip.plain ? 0.75 : 1 }
            }
        }
        Words { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: strip.sum; font.bold: true }
    }

    // ---- which days
    Row {
        id: bar
        spacing: 8
        readonly property date now: root.monday(new Date())
        readonly property string at: root.iso(root.from) + root.iso(root.to)
        readonly property var first: new Date(now0.getFullYear(), now0.getMonth(), 1, 12)
        readonly property var now0: new Date()
        Pill { main: bar.at === root.iso(bar.now) + root.iso(root.add(bar.now, 6)); label: root.t("thisweek"); onClicked: root.show(bar.now, root.add(bar.now, 6)) }
        Pill { main: bar.at === root.iso(root.add(bar.now, -7)) + root.iso(root.add(bar.now, -1)); label: root.t("lastweek"); onClicked: root.show(root.add(bar.now, -7), root.add(bar.now, -1)) }
        Pill { main: bar.at === root.iso(bar.first) + root.iso(bar.now0); label: root.t("month"); onClicked: root.show(bar.first, root.add(bar.now0, 0)) }
    }
    Row {
        anchors.right: parent.right; spacing: 4
        Words { height: 30; verticalAlignment: Text.AlignVCenter; text: root.t("from"); opacity: 0.75 }
        Day { value: root.from; onMoved: n => { const d = root.add(root.from, n); root.show(d, root.to < d ? d : root.to) } }
        Words { height: 30; verticalAlignment: Text.AlignVCenter; text: root.t("to"); opacity: 0.75 }
        Day { value: root.to; onMoved: n => { const d = root.add(root.to, n); root.show(d < root.from ? d : root.from, d) } }
    }

    // ---- the days
    Rectangle {
        id: left
        y: 44; width: 640; height: parent.height - y; radius: 20; color: "white"; border { width: 2; color: root.line }
        Words { anchors.centerIn: parent; visible: root.found === null; text: root.t(root.failed ? "failure" : "looking"); opacity: 0.7 }
        Flickable {
            id: sheet
            anchors { fill: parent; margins: 16 }
            visible: root.found !== null
            contentHeight: table.height; clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: table
                width: sheet.width; spacing: 3; opacity: looker.running ? 0.7 : 1
                Item {
                    width: parent.width; height: 34
                    Words { anchors.bottom: parent.bottom; bottomPadding: 3; text: root.t("commits"); font { pixelSize: 15; bold: true } }
                    Repeater {
                        model: root.found ? root.columns : 0
                        Column {
                            id: head
                            required property int index
                            readonly property var day: root.add(root.parse(root.found.from), index * root.step)
                            readonly property var end: root.add(root.parse(root.found.from), Math.min(root.count, (index + 1) * root.step) - 1)
                            readonly property bool now: root.step === 1 && root.iso(day) === root.iso(new Date())
                            x: 210 + index * root.cell; width: root.cell - 3
                            Words { anchors.horizontalCenter: parent.horizontalCenter; text: root.step === 1 ? root.weekday(head.day) : head.day.getDate() + (root.cell < 40 ? "" : "–" + head.end.getDate()); font { pixelSize: root.cell < 34 ? 10 : 12; bold: true } }
                            Words { anchors.horizontalCenter: parent.horizontalCenter; text: root.step === 1 ? head.day.getDate() : root.vi ? "th" + (head.day.getMonth() + 1) : root.months[head.day.getMonth()]; font { pixelSize: 11; bold: head.now } opacity: head.now ? 1 : 0.65 }
                        }
                    }
                    Words { anchors { right: parent.right; bottom: parent.bottom } bottomPadding: 3; text: root.t("total"); opacity: 0.65; font.pixelSize: 11 }
                }
                Words { visible: root.projects.length === 0; topPadding: 6; bottomPadding: 6; text: root.t("none"); opacity: 0.75 }
                Repeater {
                    model: root.projects.length
                    Item {
                        id: row
                        required property int index
                        readonly property var item: root.projects[index] ?? { path: "", name: "", days: [], total: 0 }
                        readonly property bool on: !root.without[item.path]
                        width: table.width; height: 32; opacity: on ? 1 : 0.5
                        Line { inset: 28; name: row.item.name; values: root.grouped(row.item.days); most: Math.max(1, ...root.projects.map(p => Math.max(...root.grouped(p.days)))); sum: row.item.total }
                        MouseArea { x: 26; width: parent.width - x; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: root.only(row.item) }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 6; color: row.on ? root.teal : "white"; border { width: 2; color: root.navy }
                            Words { visible: row.on; anchors.centerIn: parent; text: "✓"; font { pixelSize: 13; bold: true } }
                            MouseArea { anchors { fill: parent; margins: -5 } cursorShape: Qt.PointingHandCursor; onClicked: root.toggle(row.item) }
                        }
                    }
                }
                Line { visible: root.projects.length > 1; plain: true; inset: 28; name: root.t("total"); values: root.sums(root.projects); sum: root.projects.reduce((a, p) => a + p.total, 0) }
                Words { visible: (root.found?.unread.length ?? 0) > 0; width: parent.width; text: root.t("unread", root.found?.unread.join(", ")); color: root.bad; font.bold: true }

                Item { width: 1; height: 10; visible: games.visible }
                Words { id: games; visible: (root.found?.games.length ?? 0) > 0 || (root.found?.before ?? 0) > 0; text: root.t("games"); font { pixelSize: 15; bold: true } }
                Repeater {
                    model: root.found?.games.length ?? 0
                    Line {
                        required property int index
                        readonly property var item: root.found?.games[index] ?? { name: "", days: [], total: 0 }
                        tints: ["#EFE9FB", "#C3AEF0"]; name: item.name; values: root.grouped(item.days); most: Math.max(1, ...root.found.games.map(g => Math.max(...root.grouped(g.days)))); show: root.time; sum: root.time(item.total)
                    }
                }
                Words {
                    visible: games.visible; width: parent.width; wrapMode: Text.WordWrap; topPadding: 2; opacity: 0.7; font.pixelSize: 12
                    text: !root.found ? "" : !root.found.start ? root.t("notyet", root.time(root.found.before)) : root.t("since", root.long(root.parse(root.found.start))) + (root.found.before ? " " + root.t("before", root.time(root.found.before)) : "")
                }
            }
        }
    }

    // ---- what goes into the report
    Rectangle {
        anchors { left: left.right; leftMargin: 14; right: parent.right; top: left.top; bottom: left.bottom }
        radius: 20; color: "white"; border { width: 2; color: root.line }
        Words { x: 16; y: 14; height: 32; verticalAlignment: Text.AlignVCenter; text: root.t("report"); font { pixelSize: 15; bold: true } }
        Pill {
            anchors { right: parent.right; rightMargin: 14 } y: 14; height: 32
            main: true; on: root.picked.length > 0; label: (root.copied === "copied" ? "✓ " : "") + root.t(root.copied || "copy"); onClicked: root.copy()
        }
        Words { anchors.centerIn: parent; visible: root.found !== null && root.picked.length === 0; text: root.t(root.projects.length ? "nothing" : "none"); width: parent.width - 40; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; opacity: 0.7 }
        ListView {
            id: list
            anchors { fill: parent; margins: 16; topMargin: 58 }
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: root.picked.reduce((a, p) => a.concat([{ head: true, text: p.name }], p.commits.map(c => ({ head: false, text: c }))), [])
            delegate: Words {
                required property var modelData
                required property int index
                width: list.width; wrapMode: Text.Wrap; topPadding: modelData.head ? (index ? 12 : 0) : 3
                text: (modelData.head ? "" : "•  ") + modelData.text; font { bold: modelData.head; pixelSize: modelData.head ? 14 : 13 }
            }
        }
    }
}
