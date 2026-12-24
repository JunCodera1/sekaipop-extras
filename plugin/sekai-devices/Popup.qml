import QtQuick

// The card under the bar entry.
Item {
    id: root
    required property var host
    readonly property var t: root.host.theme
    readonly property var devices: root.host.service ? root.host.service.state : null
    readonly property bool open: root.host.popup.open

    implicitWidth: 400
    implicitHeight: Math.min(list.height + 32, root.host.popup.maxHeight)
    onOpenChanged: if (root.devices) { if (root.open) root.devices.refresh(); else { root.devices.notes = ({}); root.devices.message = null } }

    Connections {
        target: root.devices
        function onDone(verb, device, ok) { if (ok && verb !== "eject") root.host.popup.close() }
    }
    Flickable {
        anchors.fill: parent
        contentHeight: list.height + 32
        clip: true; interactive: contentHeight > height
        Loader {
            id: list
            x: 16; y: 16; width: parent.width - 32
            active: root.devices !== null
            sourceComponent: DeviceList {
                ctl: root.devices
                ink: root.t.ink; line: root.t.line; cardLine: root.t.surfaceDivider
                surface: root.t.surface; hover: root.t.surfaceHover
                accent: root.t.accentCyan; accentInk: root.t.colBorder
                bad: root.t.dark ? "#FF8FAB" : "#C2255C"; family: root.t.fontFamily
            }
        }
    }
}
