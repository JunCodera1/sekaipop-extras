// The network page of the care panel, right side: what is slow, each step of the way out, and what can be done.
import QtQuick

Column {
    id: root
    required property var net        // NetState
    readonly property color teal: "#00EFDD"
    readonly property color navy: "#4B4A6E"
    readonly property color bad: "#C2255C"
    spacing: 10

    component Words: Text { color: root.navy; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13 }
    component Pill: Rectangle {
        id: pill
        property string label
        property bool main: false
        property bool warn: false
        signal clicked()
        height: 34; width: word.implicitWidth + 28; radius: 17
        color: warn ? "#FFE1E8" : main ? (area.containsMouse ? Qt.lighter(root.teal, 1.15) : root.teal) : (area.containsMouse ? "#E4E6F5" : "white")
        border { width: 2; color: pill.warn ? root.bad : root.navy }
        Words { id: word; anchors.centerIn: parent; text: pill.label; color: pill.warn ? root.bad : root.navy; font.bold: true }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    Item {
        width: parent.width; height: 34
        Words { anchors.verticalCenter: parent.verticalCenter; text: root.net.t("title"); font { pixelSize: 15; bold: true } }
        Pill { anchors.right: parent.right; main: true; opacity: root.net.checking || root.net.busy ? 0.5 : 1; label: root.net.t(root.net.found ? "recheck" : "check"); onClicked: root.net.check() }
    }
    Words { visible: !root.net.verdict || root.net.checking; width: parent.width; wrapMode: Text.WordWrap; text: root.net.t(root.net.checking ? "checking" : "intro"); opacity: 0.8 }

    Rectangle {
        visible: root.net.verdict !== ""; opacity: root.net.checking ? 0.5 : 1
        width: parent.width; height: said.height + 24; radius: 16; color: root.net.bad || root.net.failed ? "#FFF0F3" : "#E9FFFD"; border { width: 2; color: root.net.bad || root.net.failed ? root.bad : root.teal }
        Column {
            id: said
            x: 16; y: 12; width: parent.width - 32; spacing: 4
            Words { width: parent.width; wrapMode: Text.WordWrap; text: (root.net.bad || root.net.failed ? "" : "✓  ") + root.net.verdict; color: root.net.bad || root.net.failed ? root.bad : root.navy; font { pixelSize: 16; bold: true } }
            Words { visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; text: root.net.advice }
        }
    }

    Column {         // the way out, from here on
        width: parent.width; opacity: root.net.checking ? 0.5 : 1
        Repeater {
            model: root.net.steps.length
            Item {
                id: step
                required property int index
                readonly property var item: root.net.steps[index] ?? { name: "", value: "", note: "", state: "good" }
                readonly property color tone: item.state === "bad" ? "#FF5C8A" : item.state === "poor" ? "#FFC145" : item.state === "unknown" ? "#C9CBE0" : root.teal
                width: root.width; height: 48
                Rectangle { visible: step.index > 0; x: 12; width: 2; height: 12; color: "#C9CBE0" }
                Rectangle { visible: step.index < root.net.steps.length - 1; x: 12; y: 36; width: 2; height: 12; color: "#C9CBE0" }
                Rectangle {
                    y: 12; width: 26; height: 26; radius: 13; color: step.tone; border { width: 2; color: root.navy }
                    Words { anchors.centerIn: parent; text: ({ good: "✓", poor: "!", bad: "✕", unknown: "?" })[step.item.state]; font { pixelSize: 13; bold: true } }
                }
                Words { x: 40; y: 7; width: amount.x - x - 10; text: step.item.name; font { pixelSize: 14; bold: true } }
                Words { id: amount; anchors.right: parent.right; y: 7; text: step.item.value; font { pixelSize: 14; bold: true } }
                Words { x: 40; y: 26; width: parent.width - x; text: step.item.note; font.pixelSize: 12; opacity: 0.8 }
            }
        }
    }

    Flow {
        visible: root.net.found !== null && !root.net.checking; width: parent.width; spacing: 8; opacity: root.net.busy ? 0.5 : 1
        Pill { visible: root.net.code === "portal"; main: true; label: root.net.t("signin"); onClicked: root.net.press("signin") }
        Pill { visible: !!root.net.found?.fast; warn: root.net.sure === "fast"; label: root.net.t(warn ? "sure" : "fast") + (warn ? "" : " (" + root.net.found?.fast?.signal + "%)"); onClicked: root.net.press("fast") }
        Pill { visible: root.net.found?.managed ?? false; warn: root.net.sure === "reconnect"; label: root.net.t(warn ? "sure" : "reconnect"); onClicked: root.net.press("reconnect") }
    }
    Words { visible: text !== ""; width: parent.width; wrapMode: Text.WordWrap; text: root.net.result; color: root.net.resultBad ? root.bad : root.navy; font.bold: true }
    Words { width: parent.width; wrapMode: Text.WordWrap; text: root.net.t("gamenote"); font.pixelSize: 12; opacity: 0.7 }
}
