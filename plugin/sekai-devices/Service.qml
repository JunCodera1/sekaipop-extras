import QtQuick

// One watcher for the bar entry on every monitor and for the card.
QtObject {
    id: root
    required property var host
    property DeviceState state: DeviceState { active: root.host.working }
    // what can be unplugged: everything but drives that are always connected
    readonly property var loose: root.state.items.filter(d => !d.fixed)
}
