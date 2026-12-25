// One page of the care panel: charts and facts on the left, a list on the right.
import QtQuick
import Quickshell

Column {
    id: root
    required property var hub
    required property var book
    property real limit: 900         // the most height there is
    signal leave()
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color bad: "#C2255C"
    spacing: 14

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        height: 32; width: word.implicitWidth + 26; radius: height / 2
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: pill.warn ? root.bad : root.navy }
        Words { id: word; anchors.centerIn: parent; text: pill.label; color: pill.warn ? root.bad : root.navy; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    Item {
        id: bar
        width: parent.width; height: 36
        Pill { id: arrow; height: 36; label: "‹ " + root.book.t("back"); onClicked: root.book.back() }
        Rectangle {
            anchors.left: arrow.right; anchors.leftMargin: 10
            width: Math.min(heading.implicitWidth + 40, stop.x - x - 10); height: 36; radius: 18; color: root.teal; border { width: 3; color: root.navy }
            Words { id: heading; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 24); text: root.book.title; font { pixelSize: 17; bold: true } }
        }
        Words { anchors { right: stop.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.book.program ? root.hub.notes[root.book.program.id]?.text ?? "" : ""; color: root.bad }
        Pill { id: unplug; anchors.right: parent.right; visible: root.book.kind === "drive" && (root.book.drive?.here ?? false) && (root.book.drive?.usb ?? 0) > 0; height: 36; label: root.book.t("unplug"); opacity: root.book.leaving ? 0.5 : 1; onClicked: root.book.unplug() }
        Words {
            readonly property var remark: root.book.kind === "drive" ? root.book.parted[root.book.about] ?? null : null
            anchors { right: unplug.visible ? unplug.left : parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: remark?.text ?? ""; color: remark?.bad ? root.bad : root.navy; font.bold: true
        }
        Pill {
            id: stop
            readonly property var item: root.book.program ?? { id: "", me: false }
            anchors.right: parent.right; visible: root.book.program !== null; height: 36
            warn: root.hub.sure === item.id || root.hub.stubborn === item.id; label: root.hub.label(item); opacity: root.hub.busy ? 0.5 : 1
            onClicked: root.hub.close(item)
        }
    }
    Flickable {
        id: sheet
        readonly property string page: root.book.view + "|" + root.book.place
        onPageChanged: contentY = 0
        width: parent.width; height: Math.min(contentHeight, root.limit - bar.height - foot.height - 2 * root.spacing)
        contentHeight: Math.max(one.height, two.height); clip: true; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
        Rectangle {          // how far down the page is
            visible: sheet.interactive; x: sheet.width - width; y: sheet.contentY + (sheet.height - height) * sheet.contentY / Math.max(1, sheet.contentHeight - sheet.height)
            width: 5; height: sheet.height * sheet.height / Math.max(1, sheet.contentHeight); radius: 2.5; color: root.navy; opacity: 0.45; z: 2
        }
        Column {
            id: one
            width: two.visible ? parent.width * 0.52 : parent.width; spacing: 14
            Words { visible: root.book.kind === "drive" && !root.book.drive?.here; text: root.book.t(root.book.drive?.plugged ? "idle" : "away"); font.pixelSize: 15 }
            Repeater {
                model: root.book.charts.length
                CareTrend {
                    required property int index
                    readonly property var item: root.book.charts[index] ?? { title: "", most: 0, show: v => v, series: [] }
                    width: one.width; title: item.title; most: item.most; show: item.show; series: item.series; ago: root.book.t("ago", "%1"); start: root.book.t("start")
                }
            }
            Column {         // memory: where all of it went
                id: stack
                visible: root.book.stack.length > 0; width: parent.width; spacing: 8
                readonly property real whole: Math.max(1, root.book.stack.reduce((a, s) => a + s.size, 0))
                Row {
                    spacing: 2
                    Repeater {
                        model: root.book.stack.length
                        Rectangle {
                            required property int index
                            readonly property var item: root.book.stack[index] ?? { size: 0, color: "white" }
                            width: Math.max(4, (stack.width - 6) * item.size / stack.whole); height: 22; radius: 4; color: item.color
                        }
                    }
                }
                Grid {
                    columns: 2; columnSpacing: 14; rowSpacing: 4
                    Repeater {
                        model: root.book.stack.length
                        Row {
                            id: part
                            required property int index
                            readonly property var item: root.book.stack[index] ?? { name: "", size: 0, color: "white" }
                            width: (stack.width - 14) / 2; spacing: 6
                            Rectangle { width: 12; height: 12; radius: 4; color: part.item.color; anchors.verticalCenter: parent.verticalCenter }
                            Words { text: part.item.name + "  " + root.hub.size(part.item.size); font.pixelSize: 12 }
                        }
                    }
                }
            }
            Column {         // processor: every thread
                visible: root.book.cores.length > 0; width: parent.width; spacing: 6
                Words { text: root.book.t("cores"); font { pixelSize: 12; bold: true } }
                Row {
                    id: cores
                    width: parent.width; spacing: 6
                    Repeater {
                        model: root.book.cores.length
                        Column {
                            id: core
                            required property int index
                            readonly property int use: root.book.cores[index] ?? 0
                            width: (cores.width - 6 * (root.book.cores.length - 1)) / root.book.cores.length; spacing: 3
                            Rectangle {
                                width: parent.width; height: 54; radius: 4; color: "#E4E6F5"
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(2, parent.height * core.use / 100); radius: 4; color: root.book.inks[0] }
                            }
                            Words { anchors.horizontalCenter: parent.horizontalCenter; text: core.use; font.pixelSize: 11 }
                        }
                    }
                }
            }
            Rectangle {
                visible: root.book.facts.length > 0; width: parent.width; height: facts.height + 20; radius: 14; color: "white"; border { width: 2; color: "#C9CBE0" }
                Column {
                    id: facts
                    x: 14; y: 10; width: parent.width - 28; spacing: 7
                    Repeater {
                        model: root.book.facts.length
                        Item {
                            id: fact
                            required property int index
                            readonly property var item: root.book.facts[index] ?? { name: "", value: "" }
                            width: facts.width; height: 18
                            Words { id: what; text: fact.item.name; opacity: 0.8 }
                            Words { anchors.right: parent.right; width: Math.min(implicitWidth, parent.width - what.width - 12); text: fact.item.value; font.bold: true }
                        }
                    }
                }
            }
            Rectangle {          // a drive of /etc/fstab: what the system may do without asking
                id: permit
                visible: root.book.kind === "drive" && !!root.book.drive?.uuid
                width: parent.width; height: rules.height + 22; radius: 14; color: "white"; border { width: 2; color: "#C9CBE0" }
                Column {
                    id: rules
                    x: 14; y: 11; width: parent.width - 28; spacing: 8
                    Words { text: root.book.t("permissions"); font.bold: true }
                    Repeater {
                        model: ["mount", "unplug"]
                        Item {
                            id: rule
                            required property string modelData
                            readonly property bool on: (modelData === "mount" ? root.book.drive?.auto : root.book.drive?.trusted) ?? false
                            width: rules.width; height: 26
                            Words { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; text: root.book.t(rule.modelData === "mount" ? "automount" : "nopassword") }
                            Rectangle {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 46; height: 24; radius: 12; color: rule.on ? root.teal : "#E4E6F5"; border { width: 2; color: root.navy }
                                Rectangle { x: rule.on ? 25 : 5; y: 4; width: 16; height: 16; radius: 8; color: root.navy; Behavior on x { NumberAnimation { duration: 120 } } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.book.allow(rule.modelData, !rule.on) }
                        }
                    }
                    Words { width: parent.width; wrapMode: Text.Wrap; text: root.book.t("permitnote"); font.pixelSize: 11; opacity: 0.8 }
                }
            }
        }
        Column {
            id: two
            readonly property bool home: root.book.kind === "drive"
            readonly property bool web: root.book.kind === "network"
            visible: root.book.heading !== "" || web
            x: one.width + 20; width: parent.width - x - (sheet.interactive ? 12 : 0); spacing: 8
            NetCheck { visible: two.web; width: parent.width; net: root.book.net }
            Column {         // a program's windows
                visible: (root.book.program?.titles.length ?? 0) > 0; width: parent.width; spacing: 6
                Words { text: root.book.t("windows"); font { pixelSize: 15; bold: true } }
                Repeater {
                    model: root.book.program?.titles.length ?? 0
                    Item {
                        id: win
                        required property int index
                        readonly property var item: root.book.program?.titles[index] ?? { title: "", space: "", address: "" }
                        width: two.width; height: 38
                        Column {
                            width: jump.x - 8; anchors.verticalCenter: parent.verticalCenter
                            Words { width: parent.width; text: win.item.title || "–"; font.bold: true }
                            Words { width: parent.width; text: win.item.space.startsWith("special") ? root.book.t("hidden") : root.book.t("space", win.item.space); font.pixelSize: 11; opacity: 0.8 }
                        }
                        Pill { id: jump; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: root.book.t("go"); onClicked: { root.leave(); root.book.goTo(win.item) } }
                    }
                }
            }
            Item {
                visible: !two.web; width: parent.width; height: 30
                Words { width: parent.width - (again.visible ? again.width + 8 : 0); anchors.verticalCenter: parent.verticalCenter; text: root.book.heading; elide: Text.ElideLeft; font { pixelSize: 15; bold: true } }
                Pill { id: again; visible: two.home && root.book.folders !== null; height: 28; anchors.right: parent.right; label: root.book.measuring ? root.hub.t("scanning") : root.book.t("again"); onClicked: root.book.walk() }
            }
            Pill { visible: two.home && !root.book.folders; width: parent.width; height: 40; main: true; opacity: root.book.measuring ? 0.6 : 1; label: root.book.t(root.book.measuring ? "looking" : "look"); onClicked: root.book.walk() }
            Words { visible: two.home && !root.book.folders; width: parent.width; wrapMode: Text.Wrap; text: root.book.t("looknote"); font.pixelSize: 12; opacity: 0.8 }
            Words { visible: root.book.now !== null && root.book.rows.length === 0 && !two.home && !two.web; text: root.book.t("quiet"); opacity: 0.8 }
            Repeater {
                model: root.book.rows.length
                Item {
                    id: row
                    required property int index
                    readonly property var item: root.book.rows[index] ?? { name: "", note: "", value: "", fill: 0, to: "", icon: "" }
                    readonly property bool leads: item.to !== "" || (item.deeper ?? false) || (item.unfold ?? false)
                    width: two.width; height: item.note ? 46 : 36
                    Rectangle { anchors { fill: parent; leftMargin: -6; rightMargin: -6 } radius: 10; color: "#EAFBFA"; visible: row.leads && touch.containsMouse }
                    MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; enabled: row.leads; cursorShape: Qt.PointingHandCursor; onClicked: root.book.press(row.item) }
                    Words { id: label; width: Math.min(implicitWidth, value.x - 10); y: 2; text: row.item.name + (row.leads ? "  ›" : ""); font.bold: true }
                    Words { id: value; anchors { right: open.visible ? open.left : parent.right; rightMargin: open.visible ? 10 : 0 } y: 2; text: row.item.value; font.bold: true }
                    Words { visible: text !== ""; y: 19; width: parent.width; text: row.item.note; font.pixelSize: 11; opacity: 0.8 }
                    Rectangle {
                        anchors { bottom: parent.bottom; bottomMargin: 4 } width: parent.width - (open.visible ? open.width + 10 : 0); height: 6; radius: 3; color: "#E4E6F5"
                        Rectangle { height: 6; radius: 3; color: root.book.inks[0]; width: Math.max(3, parent.width * Math.min(1, row.item.fill)) }
                    }
                    Pill { id: open; visible: !!row.item.folder; height: 26; anchors { right: parent.right; verticalCenter: parent.verticalCenter } label: root.book.t(row.item.file ? "where" : "open"); onClicked: { root.leave(); root.book.show(row.item) } }
                }
            }
        }
    }
    Words { id: foot; anchors.horizontalCenter: parent.horizontalCenter; text: root.book.t("esc"); opacity: 0.65; font.pixelSize: 12 }
}
