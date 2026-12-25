// The game hub: every game as a card, opened with the shortcut. Uses GameState.qml and GameCover.qml.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    property alias ctl: hub
    property bool open: false
    property string chosen: ""       // by id, so a new order never moves the choice
    readonly property int index: Math.max(0, hub.items.findIndex(g => g.id === chosen))

    function toggle() { if (open) { open = false; return } hub.reset(); chosen = (hub.playing[0] ?? hub.items[0])?.id ?? ""; open = true }
    function move(d) { const n = hub.items.length; if (n) chosen = hub.items[Math.max(0, Math.min(n - 1, index + d))].id }

    GameState { id: hub; onDone: (verb, id, ok) => { if (verb === "play" && ok) root.open = false } }
    GlobalShortcut { appid: "sekai-tabs"; name: "games"; onPressed: root.toggle() }
    IpcHandler {
        target: "games"
        function toggle(): void { root.toggle() }
        function status(): string { return "open=" + root.open + " chosen=" + root.chosen + " awake=" + hub.awake + " " + hub.items.map(g => g.id + ":" + hub.status(g) + ":" + hub.detail(g)).join(" | ") }
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        height: 34; radius: 17
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: pill.warn ? "#C2255C" : root.navy }
        Text { anchors.centerIn: parent; text: pill.label; textFormat: Text.PlainText; color: pill.warn ? "#C2255C" : root.navy; font { pixelSize: 14; bold: true } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekai-games"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Item {
                id: page
                anchors.fill: parent
                focus: true
                Keys.onPressed: e => {
                    e.accepted = true
                    if (e.key === Qt.Key_Escape) root.open = false
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (!e.isAutoRepeat) hub.act("play", hub.items[root.index]) }
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) root.move(-1)
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) root.move(1)
                    else if (e.key === Qt.Key_Down) root.move(grid.columns)
                    else if (e.key === Qt.Key_Up) root.move(-grid.columns)
                }
                NumberAnimation on opacity { from: 0; to: 1; duration: 120 }
                Rectangle { anchors.fill: parent; color: "#66201f35" }
                MouseArea { anchors.fill: parent; onClicked: root.open = false }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.max(grid.width, 420) + 48; height: col.height + 44
                    radius: 30; color: "#F4FBFF"; border { width: 4; color: root.navy }
                    NumberAnimation on scale { from: 0.95; to: 1; duration: 160; easing.type: Easing.OutBack }
                    MouseArea { anchors.fill: parent }
                    Column {
                        id: col
                        x: 24; y: 22; width: parent.width - 48; spacing: 16
                        Item {
                            width: parent.width; height: 36
                            Rectangle {
                                width: heading.implicitWidth + 40; height: 36; radius: 18; color: root.teal; border { width: 3; color: root.navy }
                                Text { id: heading; anchors.centerIn: parent; text: hub.t("title"); color: root.navy; font { pixelSize: 17; bold: true } }
                            }
                            Pill {
                                id: mode
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                width: 168; main: hub.mode; label: "🎮 " + hub.t(hub.mode ? "modeon" : "modeoff"); onClicked: hub.setMode(!hub.mode)
                            }
                            Text {
                                visible: text !== "" && parent.width > 640
                                anchors { right: mode.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                text: [hub.awake ? "☕ " + hub.t("awake") : "", hub.still ? hub.t("still") : ""].filter(s => s).join(" · "); color: root.navy; font { pixelSize: 14; bold: true }
                            }
                        }
                        Text { visible: hub.items.length === 0; text: hub.t(hub.watched ? "none" : "off"); color: root.navy; font.pixelSize: 15 }
                        Flickable {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: grid.width; height: Math.min(grid.height, page.height - 220)
                            contentHeight: grid.height; clip: contentHeight > height; interactive: contentHeight > height
                            // keep the chosen card in view when there are more rows than fit
                            contentY: Math.max(0, Math.min(contentHeight - height, Math.floor(root.index / grid.columns) * (grid.cardH + grid.spacing) - (height - grid.cardH) / 2))
                            Grid {
                                id: grid
                                readonly property int cardW: 232
                                readonly property int cardH: 442
                                spacing: 14
                                columns: Math.max(1, Math.min(hub.items.length, Math.floor((page.width - 140) / (cardW + spacing))))
                                Repeater {
                                    model: hub.items.length
                                    Rectangle {
                                        id: card
                                        required property int index
                                        readonly property var game: hub.items[index] ?? { id: "", name: "", cover: "", state: "absent", have: 0, all: 0, seconds: 0, speed: 0, left: 0, drive: "" }
                                        readonly property bool sel: game.id === root.chosen
                                        readonly property var remark: hub.notes[game.id] ?? null
                                        readonly property bool sharing: game.state === "downloading" || game.state === "partial" && game.all > 0
                                        width: grid.cardW; height: grid.cardH
                                        radius: 22; color: sel ? "#D6FFFB" : "white"
                                        border { width: sel ? 5 : 2; color: sel ? root.teal : "#C9CBE0" }
                                        MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.chosen = card.game.id; onDoubleClicked: hub.act("play", card.game) }

                                        GameCover {
                                            x: 11; y: 11; width: parent.width - 22; height: 284; radius: 14
                                            game: card.game; opacity: card.game.state === "drive" || card.game.state === "absent" ? 0.45 : 1
                                            Rectangle {
                                                visible: card.game.state === "playing"
                                                x: 10; y: 10; width: live.implicitWidth + 22; height: 26; radius: 13; color: root.teal; border { width: 2; color: root.navy }
                                                Text { id: live; anchors.centerIn: parent; text: "▶ " + hub.t("playing"); color: root.navy; font { pixelSize: 12; bold: true } }
                                            }
                                        }
                                        Column {
                                            x: 14; y: 303; width: parent.width - 28; spacing: 3
                                            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: card.game.name; color: root.navy; font { pixelSize: 16; bold: true } }
                                            Text {
                                                width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                                                text: card.remark?.text ?? hub.status(card.game); color: card.remark?.bad || card.game.state === "drive" ? "#C2255C" : root.navy
                                                font { pixelSize: 13; bold: card.remark !== null }
                                            }
                                            Rectangle {
                                                visible: card.sharing; width: parent.width; height: 8; radius: 4; color: "#E4E6F5"
                                                Rectangle { height: 8; radius: 4; color: root.teal; width: parent.width * Math.max(0.03, hub.share(card.game)) }
                                            }
                                            Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; text: hub.detail(card.game); color: root.navy; opacity: 0.75; font.pixelSize: 12 }
                                        }
                                        Row {
                                            x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 13; spacing: 8
                                            readonly property bool two: card.game.state === "playing"
                                            Pill {
                                                main: true; width: parent.two ? 90 : grid.cardW - 28
                                                label: hub.label(card.game); opacity: hub.busy || !hub.usable(card.game) ? 0.5 : 1
                                                onClicked: { root.chosen = card.game.id; hub.act("play", card.game) }
                                            }
                                            Pill {
                                                visible: parent.two; width: 106; warn: hub.sure === card.game.id
                                                label: hub.t(warn ? "sure" : "stop"); opacity: hub.busy ? 0.5 : 1
                                                onClicked: { root.chosen = card.game.id; hub.act("stop", card.game) }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: hub.t("hint"); color: root.navy; opacity: 0.65; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
