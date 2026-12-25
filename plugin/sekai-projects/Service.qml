import QtQuick

// One reader for the bar entry on every monitor and for the card.
QtObject {
    id: root
    required property var host
    property ProjectState state: ProjectState {}
}
