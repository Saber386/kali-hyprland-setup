// Every app, full screen. Type to search, arrows and Enter to pick, Esc or a click on empty space to leave.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: pad
    required property var dock
    signal finished()
    property bool tools: false             // which tab: normal apps or Kali tools
    property var foreign: ({})             // entries meant only for other desktops (XFCE or GNOME settings pages)
    readonly property bool open: dock.appsOpen
    readonly property string query: field.text.trim().toLowerCase()
    readonly property real cell: 142

    function isTool(e) { return e.id !== "kali-code-oss" && (e.id.startsWith("kali-") || e.categories.some(c => /kali|^\d\d/i.test(c))) }
    readonly property var all: DesktopEntries.applications.values.filter(e => !e.noDisplay && !foreign[e.id])
        .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))
    function score(e) {
        const n = e.name.toLowerCase()
        if (n.startsWith(query)) return 0
        if (n.includes(" " + query)) return 1
        if (n.includes(query)) return 2
        return (e.genericName + " " + e.keywords.join(" ") + " " + e.comment).toLowerCase().includes(query) ? 3 : 9
    }
    readonly property var results: query
        ? all.map(e => ({ e: e, s: score(e) + (isTool(e) ? 0.5 : 0) })).filter(r => r.s < 9).sort((a, b) => a.s - b.s).map(r => r.e)
        : all.filter(e => isTool(e) === tools)

    function pick(e) { if (!e || !open) return; dock.appsOpen = false; dock.launchEntry(e) }
    function iconOf(e) { return e.icon.startsWith("/") ? "file://" + e.icon : Quickshell.iconPath(e.icon, "application-x-executable") }

    Process {
        running: true
        command: ["sh", "-c", "grep -lsP '^OnlyShowIn=(?!.*Hyprland)' /usr/share/applications/*.desktop /usr/local/share/applications/*.desktop ~/.local/share/applications/*.desktop"]
        stdout: StdioCollector {
            onStreamFinished: { const o = {}; for (const f of text.split("\n")) o[f.replace(/^.*\//, "").replace(/\.desktop$/, "")] = true; pad.foreign = o }
        }
    }

    screen: Quickshell.screens.find(s => s.name === dock.appsScreen) || Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "launchpad"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { width: pad.open ? pad.width : 0; height: pad.open ? pad.height : 0 }

    property real shown: 0
    Behavior on shown { NumberAnimation { duration: pad.open ? 380 : 220; easing.type: pad.open ? Easing.OutQuint : Easing.OutCubic } }
    Component.onCompleted: shown = Qt.binding(() => open ? 1 : 0)
    onShownChanged: if (shown === 0 && !open) Qt.callLater(finished)

    Rectangle { anchors.fill: parent; color: "#b30a1016"; opacity: pad.shown }
    MouseArea { anchors.fill: parent; onClicked: pad.dock.appsOpen = false }

    Item {
        anchors.fill: parent
        opacity: pad.shown
        scale: 1.12 - 0.12 * pad.shown

        Rectangle {
            id: search
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.max(64, parent.height * 0.08) }
            width: 340; height: 40; radius: 12
            color: "#24ffffff"
            border { width: 1; color: "#30ffffff" }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
            Text {
                visible: !field.text
                anchors { left: field.left; verticalCenter: parent.verticalCenter }
                text: "Search apps"; color: "#9cf2f6fa"
                font: field.font
            }
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                verticalAlignment: TextInput.AlignVCenter
                focus: true; clip: true
                color: "#f2f6fa"; selectionColor: pad.dock.accent
                font { family: "Adwaita Sans"; pixelSize: 15 }
                onTextChanged: { grid.currentIndex = pad.query ? 0 : -1; grid.positionViewAtBeginning() }
                Keys.onPressed: e => {
                    const k = e.key
                    if (k === Qt.Key_Escape) { if (text) text = ""; else pad.dock.appsOpen = false }
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) pad.pick(pad.results[grid.currentIndex])
                    else if (k === Qt.Key_Tab) { if (!pad.query) pad.tools = !pad.tools }
                    else if (k === Qt.Key_Right) grid.step(1)
                    else if (k === Qt.Key_Left) grid.step(-1)
                    else if (k === Qt.Key_Down) grid.step(grid.currentIndex < 0 ? 1 : grid.cols)
                    else if (k === Qt.Key_Up) grid.step(-grid.cols)
                    else return
                    e.accepted = true
                }
            }
        }

        // Apps | Kali tools
        Rectangle {
            id: tabs
            anchors { horizontalCenter: parent.horizontalCenter; top: search.bottom; topMargin: 16 }
            width: 232; height: 34; radius: 17
            color: "#18ffffff"
            opacity: pad.query ? 0 : 1          // search looks through both
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Rectangle {
                x: pad.tools ? 117 : 3; y: 3; width: 112; height: 28; radius: 14
                color: "#38ffffff"
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            }
            Repeater {
                model: ["Apps", "Kali tools"]
                Text {
                    required property int index
                    required property string modelData
                    x: index ? 117 : 3; width: 112; height: 34
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: modelData; color: "#f2f6fa"
                    font { family: "Adwaita Sans"; pixelSize: 13; weight: Font.Medium }
                    MouseArea {
                        anchors.fill: parent; enabled: !pad.query; cursorShape: Qt.PointingHandCursor
                        onClicked: { pad.tools = index === 1; grid.currentIndex = -1; grid.positionViewAtBeginning() }
                    }
                }
            }
        }

        GridView {
            id: grid
            readonly property int cols: Math.max(3, Math.min(8, Math.floor(pad.width * 0.84 / pad.cell)))
            function step(by) {
                const to = currentIndex + by
                if (to >= 0 && to < count) currentIndex = to
                else if (by > 1 && currentIndex >= 0) currentIndex = count - 1
            }
            anchors { top: tabs.bottom; topMargin: 22; bottom: parent.bottom; bottomMargin: 36; horizontalCenter: parent.horizontalCenter }
            width: cols * pad.cell
            cellWidth: pad.cell; cellHeight: 138
            clip: true
            currentIndex: -1
            keyNavigationEnabled: false
            boundsBehavior: Flickable.DragAndOvershootBounds
            cacheBuffer: 600
            model: ScriptModel { values: pad.results }
            MouseArea { parent: grid; anchors.fill: parent; z: -1; onClicked: pad.dock.appsOpen = false }

            delegate: Item {
                id: app
                required property var modelData
                required property int index
                width: pad.cell; height: 138
                Rectangle {
                    anchors { fill: parent; margins: 5 }
                    radius: 18; color: "#ffffff"
                    opacity: grid.currentIndex === app.index ? 0.17 : over.containsMouse ? 0.09 : 0
                    Behavior on opacity { NumberAnimation { duration: 130 } }
                }
                Image {
                    id: pic
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 15 }
                    width: 70; height: 70
                    source: pad.iconOf(app.modelData)
                    sourceSize: Qt.size(140, 140)
                    fillMode: Image.PreserveAspectFit
                    smooth: true; mipmap: true; asynchronous: true
                    scale: over.pressed ? 0.92 : over.containsMouse ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                }
                Text {
                    anchors { top: pic.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
                    text: app.modelData.name
                    color: "#f2f6fa"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    font { family: "Adwaita Sans"; pixelSize: 13; weight: Font.Medium }
                }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pad.pick(app.modelData) }
            }
        }
        Text {
            visible: !pad.results.length
            anchors.centerIn: parent
            text: "No app matches “" + field.text + "”"
            color: "#c8f2f6fa"; font { family: "Adwaita Sans"; pixelSize: 16 }
        }
    }
}
