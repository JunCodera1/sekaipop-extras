// A line chart of the last few minutes. Point at it to read an earlier moment.
import QtQuick

Item {
    id: root
    property string title
    property var series: []          // [{ name, color, values }], newest value last, all the same length; null: not measured, below 0: lost
    property real most: 0            // the top of the scale; 0: fits the values
    property var show: v => v
    property string ago: "%1 s"
    property string start: ""       // what the left end stands for
    readonly property color ink: "#4B4A6E"
    readonly property int slots: 100
    readonly property int step: 3    // seconds between two values
    readonly property int length: series[0]?.values.length ?? 0
    readonly property real peak: most > 0 ? most : Math.max(1, ...series.map(s => Math.max(0, ...s.values))) * 1.15
    readonly property int back: area.containsMouse && length > 0 ? Math.min(length - 1, Math.max(0, Math.round((plot.width - area.mouseX) / plot.width * (slots - 1)))) : 0
    implicitHeight: 118

    component Words: Text { color: root.ink; textFormat: Text.PlainText; font.pixelSize: 12 }
    Words { text: root.title; font.bold: true }
    Row {
        anchors.right: parent.right; spacing: 14
        Words { visible: root.back > 0; text: root.ago.replace("%1", root.back * root.step); opacity: 0.75 }
        Repeater {
            model: root.series.length
            Row {
                id: key
                required property int index
                readonly property var line: root.series[index] ?? { name: "", color: root.ink, values: [] }
                spacing: 5
                Rectangle { visible: root.series.length > 1; width: 12; height: 3; radius: 1.5; color: key.line.color; anchors.verticalCenter: parent.verticalCenter }
                Words { text: (root.series.length > 1 ? key.line.name + " " : "") + (key.line.values.length ? root.show(key.line.values[key.line.values.length - 1 - root.back]) : "–"); font.bold: true }
            }
        }
    }
    Rectangle {
        y: 20; width: parent.width; height: parent.height - 20; radius: 12; color: "white"; border { width: 2; color: "#C9CBE0" }
        Words { x: 10; y: 5; text: root.show(root.peak); opacity: 0.6; font.pixelSize: 10; z: 1 }
        Words { anchors { left: parent.left; bottom: parent.bottom; leftMargin: 10; bottomMargin: 5 } text: root.start; opacity: 0.6; font.pixelSize: 10; z: 1 }
        Canvas {
            id: plot
            anchors { fill: parent; margins: 8 }
            readonly property var what: [root.series, root.peak]
            onWhatChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), w = width, h = height
                c.clearRect(0, 0, w, h); c.lineWidth = 1; c.strokeStyle = "#E4E6F5"
                for (const y of [0.5, h / 2, h - 0.5]) { c.beginPath(); c.moveTo(0, y); c.lineTo(w, y); c.stroke() }
                c.lineWidth = 2; c.lineJoin = "round"; c.lineCap = "round"
                for (const s of root.series) {
                    const n = s.values.length, x = i => w - 1 - (n - 1 - i) * (w - 2) / (root.slots - 1), y = v => h - 1 - Math.min(1, v / root.peak) * (h - 2)
                    if (!n) continue
                    const there = i => s.values[i] !== null && s.values[i] >= 0
                    c.fillStyle = "#C2255C"
                    for (let i = 0; i < n; i++) if (s.values[i] !== null && s.values[i] < 0) c.fillRect(x(i) - 1.5, h - 9, 3, 9)
                    c.strokeStyle = s.color; c.fillStyle = s.color; c.beginPath()
                    for (let i = 0; i < n; i++) if (there(i)) { if (i && there(i - 1)) c.lineTo(x(i), y(s.values[i])); else { c.moveTo(x(i), y(s.values[i])); c.lineTo(x(i) + 0.1, y(s.values[i])) } }
                    c.stroke()
                    if (there(n - 1)) { c.beginPath(); c.arc(x(n - 1) - 3, y(s.values[n - 1]), 3, 0, 7); c.fill() }
                }
            }
        }
        Rectangle { visible: root.back > 0; x: plot.x + plot.width - 1 - root.back * (plot.width - 2) / (root.slots - 1); y: plot.y; width: 1; height: plot.height; color: root.ink; opacity: 0.5 }
        MouseArea { id: area; anchors.fill: plot; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    }
}
