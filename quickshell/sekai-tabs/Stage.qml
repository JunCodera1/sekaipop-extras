// Tools for while people watch your screen: a laser dot, a spotlight, drawing, a pause screen and a focus card.
// A projector shows a copy of your screen, so whatever is drawn here is on it too. One tool at a time.
// The laser and the spotlight never take a click or a key: your slides keep working underneath.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property bool vi: false
    property bool plugged: false     // a projector is connected
    property string tool: ""         // laser, spot, draw, pause or test
    readonly property bool follows: tool === "laser" || tool === "spot"
    readonly property string helper: Quickshell.env("SEKAI_PROJECTOR") || Quickshell.env("HOME") + "/.local/bin/sekai-projector"
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property var pens: ["#FF2D55", "#00EFDD", "#FFD60A", "#FFFFFF"]
    property color pen: pens[0]
    property int thick: 5
    property string shape: "pen"

    readonly property var words: ({
        pen: ["Pen", "Bút"], arrow: ["Arrow", "Mũi tên"], rect: ["Box", "Khung"], undo: ["Undo", "Hoàn tác"], clear: ["Clear", "Xóa hết"], done: ["Done", "Xong"],
        keys: ["Esc: done · Ctrl+Z: undo · C: clear · 1–4: colour · wheel: thickness · T: hide this bar", "Esc: xong · Ctrl+Z: hoàn tác · C: xóa hết · 1–4: màu · lăn chuột: độ dày · T: ẩn thanh này"],
        pause: ["A short break", "Nghỉ một chút"], until: ["Back at %1", "Quay lại lúc %1"], soon: ["Starting again soon", "Sắp bắt đầu lại"], minutes: ["%1 min", "%1 phút"], black: ["Only black", "Đen hẳn"],
        end: ["Click or press Esc to go on", "Bấm chuột hoặc Esc để tiếp tục"],
        focus: ["Turn the focus ring until the smallest line is sharp.", "Xoay vòng lấy nét tới khi dòng nhỏ nhất rõ."], edges: ["You should see the whole teal frame, on all four sides.", "Phải thấy đủ khung xanh ở cả bốn cạnh."],
        sample: ["The quick brown fox 0123456789", "Chữ mẫu tiếng Việt: ắ ễ ộ ử 0123456789"]
    })
    function t(key, a) { return words[key][vi ? 1 : 0].replace("%1", () => a ?? "") }
    function use(name) { tool = tool === name || !["laser", "spot", "draw", "pause", "test"].includes(name) ? "" : name }
    onPluggedChanged: if (!plugged) tool = ""
    onToolChanged: { trail = []; end = 0; bare = false; if (!follows) at = null }        // from laser to spotlight the pointer stays known

    GlobalShortcut { appid: "sekai-tabs"; name: "pointer"; onPressed: root.tool = root.tool === "laser" ? "spot" : root.tool === "spot" ? "" : "laser" }
    GlobalShortcut { appid: "sekai-tabs"; name: "draw"; onPressed: root.use("draw") }
    GlobalShortcut { appid: "sekai-tabs"; name: "pause"; onPressed: root.use("pause") }
    IpcHandler {
        target: "stage"
        function use(name: string): void { root.use(name) }
        function status(): string { return "tool=" + root.tool + " at=" + JSON.stringify(root.at) + " trail=" + root.trail.length + " end=" + root.end }
    }

    // ---- where the pointer is
    property var at: null            // { x, y } over all screens
    property var trail: []           // the last places: { x, y, time }
    readonly property int life: 260  // milliseconds a piece of the trail lasts
    Process {
        command: [root.helper, "pointer"]; running: root.follows; stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(" ").map(Number); if (p.length !== 2 || p.some(isNaN) || !root.follows) return
                root.at = { x: p[0], y: p[1] }
                if (root.tool === "laser") root.trail = root.trail.concat([{ x: p[0], y: p[1], time: Date.now() }]).slice(-16)
            }
        }
        onExited: if (root.follows) root.tool = ""
    }
    Timer {                          // only while there is a trail to fade
        interval: 16; repeat: true; running: root.trail.length > 0
        onTriggered: { const now = Date.now(); root.trail = root.trail.filter(p => now - p.time < root.life) }
    }

    // ---- the pause
    property real end: 0             // when it is over, in milliseconds; 0: not said
    property bool bare: false        // nothing but black
    property real now: 0
    Timer { interval: 500; repeat: true; triggeredOnStart: true; running: root.tool === "pause"; onTriggered: root.now = Date.now() }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool chosen: false
        signal clicked()
        width: name.implicitWidth + 26; height: 32; radius: 16; border { width: 2; color: root.navy }
        color: chosen ? root.teal : area.containsMouse ? "#E4E6F5" : "white"
        Text { id: name; anchors.centerIn: parent; text: pill.label; color: root.navy; font { pixelSize: 13; bold: true } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    component Laser: Item {
        id: laser
        required property var screen
        visible: root.at !== null
        Repeater {
            model: 15
            Rectangle {
                required property int index
                readonly property var a: root.trail[index] ?? null
                readonly property var b: root.trail[index + 1] ?? null
                readonly property real part: (index + 1) / Math.max(1, root.trail.length)      // thin and faint at the far end
                visible: a !== null && b !== null
                width: visible ? Math.hypot(b.x - a.x, b.y - a.y) + height : 0; height: 3 + 9 * part; radius: height / 2
                x: visible ? (a.x + b.x) / 2 - laser.screen.x - width / 2 : 0; y: visible ? (a.y + b.y) / 2 - laser.screen.y - height / 2 : 0
                rotation: visible ? Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI : 0
                color: "#FF1F3D"; opacity: 0.55 * part
            }
        }
        Rectangle {
            width: 34; height: 34; radius: 17; color: "#40FF1F3D"
            x: (root.at?.x ?? 0) - laser.screen.x - 17; y: (root.at?.y ?? 0) - laser.screen.y - 17
            Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: "#FF1F3D"; border { width: 2; color: "#FFD9DE" } }
        }
    }

    component Spot: Item {           // the hole is cut by the odd-even rule and moved as a shape, as Presenter Overlay does it (MIT, notice in StageDraw.qml)
        id: spot
        required property var screen
        readonly property real size: Math.round(height * 0.17)
        readonly property real px: (root.at?.x ?? -9999) - screen.x
        readonly property real py: (root.at?.y ?? -9999) - screen.y
        visible: root.at !== null
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "#B8101020"; strokeWidth: 0; strokeColor: "transparent"; fillRule: ShapePath.OddEvenFill
                PathMove { x: 0; y: 0 } PathLine { x: spot.width; y: 0 } PathLine { x: spot.width; y: spot.height } PathLine { x: 0; y: spot.height } PathLine { x: 0; y: 0 }
                PathAngleArc { centerX: spot.px; centerY: spot.py; radiusX: spot.size; radiusY: spot.size; startAngle: 0; sweepAngle: 360; moveToStart: true }
            }
        }
        Rectangle { x: spot.px - spot.size; y: spot.py - spot.size; width: spot.size * 2; height: width; radius: spot.size; color: "transparent"; border { width: 3; color: root.teal } }
    }

    component Draw: Item {
        id: draw
        property bool bar: true
        focus: true
        Keys.onPressed: e => {
            e.accepted = true
            if (e.key === Qt.Key_Escape) root.tool = ""
            else if (e.key === Qt.Key_Z && e.modifiers & Qt.ControlModifier) { if (e.modifiers & Qt.ShiftModifier) layer.redo(); else layer.undo() }
            else if (e.key === Qt.Key_C || e.key === Qt.Key_Delete) layer.clear()
            else if (e.key === Qt.Key_T) bar = !bar
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_4) root.pen = root.pens[e.key - Qt.Key_1]
        }
        StageDraw { id: layer; anchors.fill: parent; tool: root.shape; penColor: root.pen; penWidth: root.thick }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.CrossCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: m => { if (m.button === Qt.LeftButton) layer.begin(m.x, m.y); else if (!layer.drawing) layer.undo() }
            onPositionChanged: m => layer.extend(m.x, m.y)
            onReleased: m => { if (m.button === Qt.LeftButton) layer.commit() }
            onCanceled: layer.cancel()
            onWheel: w => root.thick = Math.max(2, Math.min(24, root.thick + (w.angleDelta.y > 0 ? 1 : -1)))
        }
        Rectangle {
            visible: draw.bar && !layer.drawing
            anchors { bottom: parent.bottom; bottomMargin: 26; horizontalCenter: parent.horizontalCenter }
            width: tools.width + 36; height: tools.height + 22; radius: 24; color: "#F4FBFF"; border { width: 4; color: root.navy }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            Column {
                id: tools
                anchors.centerIn: parent; spacing: 6
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                    Repeater { model: ["pen", "arrow", "rect"]; Pill { required property string modelData; label: root.t(modelData); chosen: root.shape === modelData; onClicked: root.shape = modelData } }
                    Repeater {
                        model: root.pens
                        Rectangle {
                            required property string modelData
                            readonly property bool chosen: Qt.colorEqual(root.pen, modelData)
                            width: 32; height: 32; radius: 16; color: chosen ? root.navy : "transparent"
                            Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: parent.modelData; border { width: 2; color: parent.chosen ? "white" : root.navy } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.pen = parent.modelData }
                        }
                    }
                    Item {
                        width: 28; height: 32
                        Rectangle { anchors.centerIn: parent; width: root.thick; height: width; radius: width / 2; color: root.navy }
                    }
                    Pill { label: root.t("undo"); opacity: layer.canUndo ? 1 : 0.4; onClicked: layer.undo() }
                    Pill { label: root.t("clear"); opacity: layer.canUndo ? 1 : 0.4; onClicked: layer.clear() }
                    Pill { label: root.t("done"); chosen: true; onClicked: root.tool = "" }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("keys"); color: root.navy; opacity: 0.8; font.pixelSize: 12 }
            }
        }
    }

    component Pause: Rectangle {
        id: pause
        readonly property real rest: Math.max(0, Math.ceil((root.end - root.now) / 1000))
        property bool choosing: true
        color: "black"; focus: true
        Keys.onEscapePressed: root.tool = ""
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: pause.choosing ? Qt.ArrowCursor : Qt.BlankCursor; onClicked: root.tool = ""; onPositionChanged: { pause.choosing = true; calm.restart() } }
        Timer { id: calm; interval: 5000; running: true; onTriggered: pause.choosing = false }
        Column {
            visible: !root.bare; anchors.centerIn: parent; spacing: 18
            ChibiSprite {
                id: miyu
                anchors.horizontalCenter: parent.horizontalCenter; size: Math.round(pause.height * 0.24); sheet: Qt.resolvedUrl("chibi/miyu.webp")
                property int step: 0
                frame: [24, 25, 26, 25, 26, 27][step % 6]
                Timer { interval: 320; repeat: true; running: pause.visible && !root.bare; onTriggered: miyu.step++ }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.end === 0 ? root.t("pause") : pause.rest > 0 ? root.t("until", Qt.formatTime(new Date(root.end), "HH:mm")) : root.t("soon"); color: "white"; font { pixelSize: Math.round(pause.height * 0.055); bold: true } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; visible: pause.rest > 0; text: Math.floor(pause.rest / 60) + ":" + String(pause.rest % 60).padStart(2, "0"); color: root.teal; font { pixelSize: Math.round(pause.height * 0.13); bold: true; features: ({ tnum: 1 }) } }
        }
        MouseArea { visible: pause.choosing; anchors.centerIn: choices; width: choices.width + 60; height: choices.height + 40 }      // a near miss should not end the pause
        Column {
            id: choices
            visible: pause.choosing; spacing: 10
            anchors { bottom: parent.bottom; bottomMargin: 34; horizontalCenter: parent.horizontalCenter }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                Repeater {
                    model: [5, 10, 15, 20]
                    Pill { required property int modelData; label: root.t("minutes", modelData); onClicked: { root.bare = false; root.now = Date.now(); root.end = root.now + modelData * 60000 } }
                }
                Pill { label: root.t("black"); chosen: root.bare; onClicked: root.bare = !root.bare }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("end"); color: "#A9A8C4"; font.pixelSize: 13 }
        }
    }

    component Test: Rectangle {      // to focus a projector and see whether it cuts off the edges
        id: test
        color: "black"; focus: true
        Keys.onPressed: e => { e.accepted = true; root.tool = "" }
        MouseArea { anchors.fill: parent; onClicked: root.tool = "" }
        Repeater { model: 15; Rectangle { required property int index; x: Math.round(test.width * (index + 1) / 16); width: 1; height: test.height; color: "#3A3A4C" } }
        Repeater { model: 8; Rectangle { required property int index; y: Math.round(test.height * (index + 1) / 9); height: 1; width: test.width; color: "#3A3A4C" } }
        Rectangle { anchors.fill: parent; color: "transparent"; border { width: 4; color: root.teal } }
        Rectangle { anchors.centerIn: parent; width: test.height * 0.86; height: width; radius: width / 2; color: "transparent"; border { width: 2; color: "white" } }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: test.height * 0.13 }
            Repeater { model: 11; Rectangle { required property int index; width: test.width * 0.04; height: test.height * 0.07; color: Qt.rgba(index / 10, index / 10, index / 10, 1); border { width: 1; color: "#55556A" } } }
        }
        Rectangle {
            anchors.centerIn: parent; width: lines.width + 48; height: lines.height + 32; color: "black"
            Column {
                id: lines
                anchors.centerIn: parent; spacing: 10
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("focus"); color: root.teal; font { pixelSize: 26; bold: true } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("edges"); color: root.teal; font { pixelSize: 26; bold: true } }
                Repeater { model: [40, 28, 20, 14, 10]; Text { required property int modelData; anchors.horizontalCenter: parent?.horizontalCenter; text: root.t("sample"); color: "white"; font.pixelSize: modelData } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.t("end"); color: "#A9A8C4"; font.pixelSize: 16 }
            }
        }
    }

    component Sheet: PanelWindow {
        id: win
        required property var modelData
        property bool grabs: true
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay                // above slides that fill the screen
        WlrLayershell.namespace: "sekai-stage"
        WlrLayershell.keyboardFocus: grabs ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: grabs ? null : nothing
        Region { id: nothing }
        Loader {
            anchors.fill: parent; focus: win.grabs
            sourceComponent: ({ laser: laser, spot: spot, draw: draw, pause: pause, test: test })[root.tool] ?? null
            Component { id: laser; Laser { screen: win.modelData } }
            Component { id: spot; Spot { screen: win.modelData } }
            Component { id: draw; Draw {} }
            Component { id: pause; Pause {} }
            Component { id: test; Test {} }
        }
    }
    // Two kinds of window that never turn into each other: one that ever had the keyboard, even for a moment,
    // would keep the arrow keys from your slides. So these look at the tool itself, not at something worked out from it.
    Variants { model: ["laser", "spot"].includes(root.tool) ? Quickshell.screens : []; Sheet { grabs: false } }
    Variants { model: ["draw", "pause", "test"].includes(root.tool) ? Quickshell.screens : []; Sheet {} }
}
