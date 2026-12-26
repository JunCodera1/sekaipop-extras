// A card for when a projector or TV is plugged in: your screen is already on it, and here you choose where the
// sound goes and what else happens meanwhile. All the work is done by ~/.local/bin/sekai-projector.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property var friend: null        // Chibi: the card sits above her
    signal tool(string name)         // one of the presenting tools was chosen
    readonly property string helper: Quickshell.env("SEKAI_PROJECTOR") || Quickshell.env("HOME") + "/.local/bin/sekai-projector"
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    property var now: null           // what sekai-projector says
    property bool panel: false       // opened with the shortcut: stays until closed
    property bool news: false        // just plugged in or out: shown for a while
    property bool hovered: false
    readonly property bool on: now?.on ?? false
    property bool tuning: false      // the picture settings are open
    property bool settled: false     // sound outputs turn up a few seconds after the picture
    readonly property bool visible: now !== null && (panel || news)
    readonly property bool vi: now?.lang === "vi"

    readonly property var words: ({
        title: ["Projector", "Máy chiếu"], some: ["Projector or TV", "Máy chiếu hoặc TV"],
        shown: ["Showing your screen", "Đang chiếu màn hình của bạn"], hidden: ["Picture is hidden", "Đang ẩn hình"], notyet: ["Not showing your screen", "Chưa chiếu được màn hình"],
        none: ["Nothing is plugged in", "Chưa cắm máy chiếu"], nonehint: ["Plug in the HDMI cable and your screen appears on it.", "Cắm dây HDMI là màn hình của bạn tự hiện lên."],
        nohost: ["Only works when SekaiPop runs inside KWin", "Chỉ dùng được khi SekaiPop chạy trong KWin"],
        off: ["Unplugged. Sound and notifications are back as they were.", "Đã rút. Âm thanh và thông báo đã về như cũ."],
        picture: ["Show my screen", "Chiếu màn hình"], awake: ["Do not sleep or lock", "Không tự ngủ, không tự khóa"], quiet: ["Hide notifications", "Ẩn thông báo"],
        sound: ["Sound from", "Phát tiếng ở"], screen: ["Projector", "Máy chiếu"], speaker: ["Laptop", "Laptop"], jack: ["Audio jack", "Loa, tai nghe cắm dây"],
        tune: ["Adjust the picture", "Chỉnh hình"], down: ["Upside down (hung from the ceiling)", "Lật ngược (máy treo trần)"], back: ["Swap left and right (seen from behind)", "Đổi trái phải (chiếu từ sau màn)"],
        colors: ["Colours", "Kiểu màu"], normal: ["Normal", "Thường"], bright: ["Bright room", "Phòng sáng"], film: ["Film", "Xem phim"],
        light: ["Brightness", "Độ sáng"], reset: ["Back to normal", "Về như ban đầu"], kept: ["Remembered for this projector", "Được nhớ riêng cho máy chiếu này"],
        tools: ["While you present", "Khi đang trình chiếu"], laser: ["Laser", "Laser"], spot: ["Spotlight", "Rọi sáng"], draw: ["Draw", "Vẽ"], pause: ["Pause", "Nghỉ"], test: ["Focus", "Canh nét"],
        toolhint: ["Ctrl+Super+L laser and spotlight, B draw, N pause. Super+= and Super+− zoom.", "Ctrl+Super+L laser, rọi sáng · B vẽ · N nghỉ. Super+= và Super+− phóng to, thu nhỏ."],
        silent: ["The projector offers no sound", "Máy chiếu này không nhận tiếng"]
    })
    function t(key) { return words[key][vi ? 1 : 0] }
    function play(name) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/sekai-sound", "play", name]) }
    function linger(ms) { news = true; hide.interval = ms; hide.restart() }
    function dismiss() { panel = false; tuning = false; news = false; hide.stop() }
    function toggle() { if (visible) dismiss(); else panel = true }
    function set(name, to, screen) { helperRun.write(JSON.stringify({ set: name, to: to, screen: screen }) + "\n"); if (news) hide.restart() }

    function update(state) {
        const before = now; now = state
        if (!state.on) tuning = false
        if (before === null || before.on === state.on) return        // what was plugged in at login is not news
        play(state.on ? "device" : "device-off"); linger(state.on ? 14000 : 5000)
    }
    Process {
        id: helperRun
        command: [root.helper, "watch"]; running: true; stdinEnabled: true
        stdout: SplitParser { onRead: line => { try { root.update(JSON.parse(line)) } catch (e) { console.warn("sekai-projector:", e) } } }
        onExited: again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: helperRun.running = true }
    onOnChanged: { settled = false; if (on) settle.restart() }
    Timer { id: settle; interval: 6000; onTriggered: root.settled = true }
    Timer { id: hide; onTriggered: if (root.hovered) restart(); else root.news = false }

    GlobalShortcut { appid: "sekai-tabs"; name: "projector"; onPressed: root.toggle() }
    IpcHandler {
        target: "projector"
        function toggle(): void { root.toggle() }
        function status(): string { return "visible=" + root.visible + " " + JSON.stringify(root.now) }
    }

    component Switch: Item {
        id: line
        property string label
        property bool checked
        signal clicked()
        width: parent?.width ?? 0; height: 34
        Text { anchors { left: parent.left; right: track.left; rightMargin: 10; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: line.label; color: root.navy; font { pixelSize: 14; bold: true } }
        Rectangle {
            id: track
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 50; height: 26; radius: 13; color: line.checked ? root.teal : "#E4E6F5"; border { width: 2; color: root.navy }
            Rectangle {
                x: line.checked ? 27 : 5; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: line.checked ? root.navy : "white"; border { width: 2; color: root.navy }
                Behavior on x { NumberAnimation { duration: 120 } }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: line.clicked() }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool chosen: false
        property real most: 340
        signal clicked()
        width: Math.min(most, name.implicitWidth + 30); height: 32; radius: 16; opacity: enabled ? 1 : 0.4
        color: chosen ? root.teal : area.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
        Text {
            id: name
            anchors.centerIn: parent; width: Math.min(implicitWidth, pill.most - 30); elide: Text.ElideRight; textFormat: Text.PlainText
            text: (pill.chosen ? "✓ " : "") + pill.label; color: root.navy; font { pixelSize: 13; bold: true }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    LazyLoader {
        active: root.visible
        PanelWindow {
            anchors { bottom: true; right: true }
            margins { right: 20; bottom: root.friend?.visible ? 210 : 24 }
            implicitWidth: 400; implicitHeight: Math.max(1, box.height)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay                // also above a film that fills the screen
            WlrLayershell.namespace: "sekai-projector"
            WlrLayershell.keyboardFocus: root.panel ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            Rectangle {
                id: box
                width: 400; height: body.y + body.height + 18
                radius: 26; color: "#F4FBFF"; border { width: 4; color: root.navy }
                focus: true
                Keys.onEscapePressed: root.dismiss()
                HoverHandler { onHoveredChanged: root.hovered = hovered }
                Component.onDestruction: root.hovered = false
                NumberAnimation on x { from: 60; to: 0; duration: 220; easing.type: Easing.OutBack }
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }

                Rectangle {
                    x: 18; y: 16; width: heading.implicitWidth + 30; height: 30; radius: 15; color: root.teal; border { width: 3; color: root.navy }
                    Text { id: heading; anchors.centerIn: parent; text: root.t("title"); font { pixelSize: 14; bold: true } color: root.navy }
                }
                Rectangle {
                    x: parent.width - 48; y: 16; width: 30; height: 30; radius: 15; color: shut.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
                    Text { anchors.centerIn: parent; text: "✕"; font { pixelSize: 13; bold: true } color: root.navy }
                    MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; onClicked: root.dismiss() }
                }

                Column {
                    id: body
                    x: 22; y: 60; width: parent.width - 44; spacing: 8

                    Text {
                        visible: !root.on; width: parent.width; wrapMode: Text.Wrap; color: root.navy; font { pixelSize: 15; bold: true }
                        text: !root.now?.host ? root.t("nohost") : root.panel ? root.t("none") : root.t("off")
                    }
                    Text { visible: !root.on && root.panel && (root.now?.host ?? false); width: parent.width; wrapMode: Text.Wrap; color: root.navy; font.pixelSize: 13; text: root.t("nonehint") }

                    Repeater {
                        model: root.on ? root.now.screens : []
                        Column {
                            required property var modelData
                            width: body.width; spacing: 1
                            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: modelData.name || root.t("some"); color: root.navy; font { pixelSize: 17; bold: true } }
                            Text {
                                readonly property bool bad: !modelData.shown && root.now.picture
                                width: parent.width; elide: Text.ElideRight; color: bad ? "#C2255C" : root.navy; font.pixelSize: 13
                                text: root.t(modelData.shown ? "shown" : root.now.picture ? "notyet" : "hidden")
                            }
                            Item { visible: modelData.shown; width: 1; height: 5 }
                            Pill {
                                visible: modelData.shown; chosen: root.tuning; label: root.t("tune")
                                onClicked: { root.tuning = !root.tuning; if (root.tuning) root.panel = true }       // stays open while you try things
                            }
                            Column {
                                id: tuner
                                readonly property var o: parent.modelData
                                visible: root.tuning && o.shown
                                width: parent.width; topPadding: 6; spacing: 4
                                Switch { label: root.t("down"); checked: tuner.o.down; onClicked: root.set("down", !checked, tuner.o.id) }
                                Switch { label: root.t("back"); checked: tuner.o.back; onClicked: root.set("back", !checked, tuner.o.id) }
                                Text { visible: tuner.o.color !== null; text: root.t("colors"); color: root.navy; font { pixelSize: 14; bold: true } }
                                Row {
                                    visible: tuner.o.color !== null; spacing: 8
                                    Repeater {
                                        model: [["", "normal"], ["bright", "bright"], ["film", "film"]]
                                        Pill { required property var modelData; label: root.t(modelData[1]); chosen: tuner.o.color === modelData[0]; onClicked: root.set("color", modelData[0], tuner.o.id) }
                                    }
                                }
                                Item {
                                    visible: tuner.o.light !== null; width: parent.width; height: 38
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: root.t("light"); color: root.navy; font { pixelSize: 14; bold: true } }
                                    Row {
                                        anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                                        Pill { label: "−"; enabled: tuner.o.light > 30; onClicked: root.set("light", tuner.o.light - 10, tuner.o.id) }
                                        Text { width: 44; height: 32; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: tuner.o.light + "%"; color: root.navy; font { pixelSize: 14; bold: true } }
                                        Pill { label: "+"; enabled: tuner.o.light < 100; onClicked: root.set("light", tuner.o.light + 10, tuner.o.id) }
                                    }
                                }
                                Pill {
                                    visible: tuner.o.down || tuner.o.back || !!tuner.o.color || (tuner.o.light ?? 100) < 100
                                    label: root.t("reset"); onClicked: root.set("reset", true, tuner.o.id)
                                }
                                Text { text: root.t("kept"); color: root.navy; opacity: 0.8; font.pixelSize: 12 }
                            }
                        }
                    }
                    Column {
                        visible: root.on; width: parent.width; spacing: 2
                        Rectangle { width: parent.width; height: 2; radius: 1; color: "#DDE0F0" }
                        Switch { label: root.t("picture"); checked: root.now?.picture ?? false; onClicked: root.set("picture", !checked) }
                        Switch { label: root.t("quiet"); checked: root.now?.quiet ?? false; onClicked: root.set("quiet", !checked) }
                        Switch { label: root.t("awake"); checked: root.now?.awake ?? false; onClicked: root.set("awake", !checked) }
                        Rectangle { width: parent.width; height: 2; radius: 1; color: "#DDE0F0" }
                    }
                    Text { visible: root.on; text: root.t("sound"); color: root.navy; font { pixelSize: 14; bold: true } }
                    Flow {
                        visible: root.on; width: parent.width; spacing: 8
                        Repeater {
                            model: root.on ? root.now.sounds : []
                            Pill {
                                required property var modelData
                                chosen: modelData.id === root.now?.sound; most: body.width
                                label: root.words[modelData.kind] ? root.t(modelData.kind) : modelData.name
                                onClicked: root.set("sound", modelData.id)
                            }
                        }
                    }
                    Rectangle { visible: root.on; width: parent.width; height: 2; radius: 1; color: "#DDE0F0" }
                    Text { text: root.t("tools"); color: root.navy; font { pixelSize: 14; bold: true } }
                    Flow {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: ["laser", "spot", "draw", "pause", "test"]
                            Pill { required property string modelData; label: root.t(modelData); onClicked: { root.dismiss(); root.tool(modelData) } }
                        }
                    }
                    Text { width: parent.width; wrapMode: Text.Wrap; text: root.t("toolhint"); color: root.navy; opacity: 0.8; font.pixelSize: 12 }
                    Text { visible: root.on && root.settled && !(root.now?.sounds ?? []).some(s => s.kind === "screen"); text: root.t("silent"); color: root.navy; opacity: 0.8; font.pixelSize: 12 }
                }
            }
        }
    }
}
