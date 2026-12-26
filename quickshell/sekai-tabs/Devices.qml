// Panel for USB drives, memory cards and phones: a card when something is plugged in, everything with
// the shortcut. Uses DeviceState.qml and DeviceList.qml.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    property alias ctl: devices
    property bool quiet: false       // the rescue card is telling the same story
    property bool panel: false       // opened with the shortcut: shows everything until closed
    property bool hovered: false     // the pointer is on the panel: do not hide it
    property var fresh: []           // just plugged in: shown for a while
    property bool telling: false     // the message is news here
    readonly property var shown: panel ? devices.items : devices.items.filter(d => fresh.includes(d.id))
    readonly property bool visible: panel || ((shown.length > 0 || telling && devices.message !== null) && !quiet && !(ToplevelManager.activeToplevel?.fullscreen ?? false))

    function play(name) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/sekai-sound", "play", name]) }
    function linger(ms) { hide.interval = ms; hide.restart() }
    function dismiss() { panel = false; fresh = []; telling = false; devices.message = null; hide.stop() }
    function toggle() { if (panel) dismiss(); else { devices.notes = ({}); panel = true; devices.refresh() } }

    DeviceState {
        id: devices
        onPlugged: ids => { root.fresh = root.fresh.concat(ids); root.play("device"); root.linger(10000) }
        onUnplugged: badly => { if (badly) { root.telling = true; root.linger(15000) } root.play("device-off") }
        onDone: (verb, device, ok) => {
            if (verb === "eject" && ok) { root.telling = true; root.fresh = root.fresh.filter(i => i !== device.id); root.linger(8000) }
            else if (!ok || verb === "files") root.linger(12000)
            else { root.panel = false; root.linger(2500) }
        }
    }
    Timer { id: hide; onTriggered: { if (root.visible && root.hovered || devices.busy) { restart(); return } root.fresh = []; root.telling = false; devices.message = null } }

    GlobalShortcut { appid: "sekai-tabs"; name: "devices"; onPressed: root.toggle() }
    IpcHandler {
        target: "devices"
        function toggle(): void { root.toggle() }
        function status(): string { return "visible=" + root.visible + " panel=" + root.panel + " items=" + devices.items.map(d => devices.title(d)).join("|") + " shown=" + root.shown.length + " message=" + (devices.message?.text ?? "") }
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
                width: 440; height: list.y + list.height + 16
                radius: 26; color: "#F4FBFF"; border { width: 4; color: root.navy }
                focus: true
                Keys.onEscapePressed: root.dismiss()
                HoverHandler { onHoveredChanged: root.hovered = hovered }
                Component.onDestruction: root.hovered = false
                NumberAnimation on x { from: 60; to: 0; duration: 220; easing.type: Easing.OutBack }
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }

                Rectangle {
                    x: 18; y: 16; width: heading.implicitWidth + 30; height: 30; radius: 15; color: root.teal; border { width: 3; color: root.navy }
                    Text { id: heading; anchors.centerIn: parent; text: devices.t("title"); font { pixelSize: 14; bold: true } color: root.navy }
                }
                Rectangle {
                    x: parent.width - 48; y: 16; width: 30; height: 30; radius: 15; color: shut.containsMouse ? "#E4E6F5" : "white"; border { width: 2; color: root.navy }
                    Text { anchors.centerIn: parent; text: "✕"; font { pixelSize: 13; bold: true } color: root.navy }
                    MouseArea { id: shut; anchors.fill: parent; hoverEnabled: true; onClicked: root.dismiss() }
                }
                DeviceList { id: list; x: 18; y: 58; width: parent.width - 36; ctl: devices; shown: root.shown; sayNone: root.panel }
            }
        }
    }
}
