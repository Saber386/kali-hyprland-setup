// Mac-style dock. Touch the bottom-centre edge of a screen to bring it up. An empty workspace shows a glimpse of it.
// The last tile (...) opens every app, see Launchpad.qml. By command: qs -c dock ipc call dock apps
// Always visible instead: qs -c dock ipc call dock always    Back to pop-up: qs -c dock ipc call dock auto
// Click: open, or focus and cycle its windows. Middle click: new window.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland

ShellRoot {
    id: root

    // ---------------- look
    readonly property real base: 50        // icon size at rest
    readonly property real peak: 86        // icon size under the pointer
    readonly property real reach: 165      // how far the magnification spreads
    readonly property real gap: 9
    readonly property real pad: 9
    readonly property real edge: 8         // distance from the screen edge
    readonly property real glimpse: 15     // how much shows on an empty workspace
    readonly property real barH: base + pad * 2 + 4
    readonly property color accent: (colors.text().match(/accent\s+(#[0-9a-fA-F]{6})/) || [0, "#4dbcff"])[1]
    readonly property bool always: modeFile.text().trim() === "always"

    // ---------------- pinned apps, left to right. match: window class; fill: share of the tile the picture covers
    readonly property string hicolor: "/usr/share/icons/hicolor/"
    readonly property var pinned: [
        { key: "whatsapp", name: "WhatsApp", match: /hnpfjngllnobngcgfapefoaidbinmjnm|whatsapp/i, top: "#ffffff", bottom: "#eef3f0", fill: 1.06,
          icon: Quickshell.env("HOME") + "/.local/share/icons/hicolor/512x512/apps/brave-hnpfjngllnobngcgfapefoaidbinmjnm-Default.png",
          run: ["/opt/brave.com/brave/brave-browser", "--profile-directory=Default", "--app-id=hnpfjngllnobngcgfapefoaidbinmjnm"] },
        { key: "discord", name: "Discord", match: /^discord$/i, top: "#5662f6", bottom: "#5662f6", fill: 1,
          icon: "/usr/share/pixmaps/discord.png", run: ["discord"] },
        { key: "chatgpt", name: "ChatGPT", match: /chatgpt|openai/i, top: "#fdfdfd", bottom: "#ececec", fill: 1.25,
          icon: "/usr/share/pixmaps/chatgpt.png", run: ["chatgpt"] },
        { key: "terminal", name: "Terminal", match: /^kitty$/i, top: "#3b4048", bottom: "#0e1013", fill: 0, icon: "", run: ["kitty"] },
        { key: "brave", name: "Brave", match: /^brave-browser$/i, top: "#ffffff", bottom: "#ece9f1", fill: 0.76,
          icon: hicolor + "256x256/apps/brave-browser.png", run: ["brave-browser"] },
        { key: "spotify", name: "Spotify", match: /spotify/i, top: "#2a2d2b", bottom: "#0c0d0c", fill: 0.78,
          icon: hicolor + "256x256/apps/spotify-client.png", run: ["spotify", "--disable-gpu"] }
    ]

    // ---------------- recent apps: the last 3 opened that are not pinned
    property var recentIds: []
    readonly property var recents: recentIds.map(id => DesktopEntries.byId(id)).filter(e => e).map(e => ({
        key: "r:" + e.id, name: e.name, entry: e, top: "#33ffffff", bottom: "#1affffff", fill: 0.8,
        icon: Quickshell.iconPath(e.icon, "application-x-executable") }))
    readonly property var allApps: ({ key: "apps", name: "All apps", match: /^$/, top: "#4a5563", bottom: "#1b222b", fill: 0, icon: "" })
    readonly property var items: pinned.concat([{ key: "sep", sep: true }], recents, [allApps])

    property bool appsOpen: false
    property string appsScreen: ""
    function showApps(screen) { appsScreen = screen; appsOpen = true; launchpad.active = true }
    LazyLoader { id: launchpad; Launchpad { dock: root; onFinished: launchpad.active = false } }

    function owns(item, w) {
        if (item.match) return item.match.test(w.appId)
        const e = DesktopEntries.heuristicLookup(w.appId)
        return !!e && !!item.entry && e.id === item.entry.id
    }
    function windowsOf(item) { return item.sep ? [] : ToplevelManager.toplevels.values.filter(w => w.appId && owns(item, w)) }
    // straight to Hyprland: a normal activate request is ignored while misc:focus_on_activate is off
    function focus(w) {
        const h = Hyprland.toplevels.values.find(t => t.wayland === w)
        if (h) Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + h.address + '" })')
        else w.activate()
    }
    function press(item, fresh, screen) {  // true when it started something new
        if (item === allApps) { showApps(screen); return false }
        const wins = windowsOf(item)
        if (!wins.length || fresh) { launch(item); return true }
        focus(wins[(wins.findIndex(w => w.activated) + 1) % wins.length])
        return false
    }
    function launch(item) { item.entry ? launchEntry(item.entry) : Quickshell.execDetached(item.run) }
    function launchEntry(e) {              // entry.execute() would ignore Terminal=true
        Quickshell.execDetached({ command: e.runInTerminal ? ["kitty"].concat(e.command) : e.command, workingDirectory: e.workingDirectory || Quickshell.env("HOME") })
    }
    function noteActive() {
        const w = ToplevelManager.activeToplevel
        if (!w || !w.appId || pinned.some(p => p.match.test(w.appId))) return
        const e = DesktopEntries.heuristicLookup(w.appId)
        if (!e || e.noDisplay || recentIds[0] === e.id) return
        recentIds = [e.id].concat(recentIds.filter(i => i !== e.id)).slice(0, 3)
        recentFile.setText(recentIds.join("\n") + "\n")
    }
    Connections { target: ToplevelManager; function onActiveToplevelChanged() { note.restart() } }
    Timer { id: note; interval: 400; onTriggered: root.noteActive() }   // the class can arrive just after the window

    FileView {
        id: recentFile
        path: Quickshell.statePath("recent"); printErrors: false; blockLoading: true
        Component.onCompleted: { root.recentIds = text().split("\n").filter(l => l); note.restart() }
    }
    FileView { id: modeFile; path: Quickshell.shellPath("mode"); watchChanges: true; onFileChanged: reload(); printErrors: false; blockLoading: true }
    FileView { id: colors; path: Quickshell.env("HOME") + "/.config/waybar/wallpal-colors.css"; watchChanges: true; onFileChanged: reload(); printErrors: false; blockLoading: true }
    IpcHandler {
        target: "dock"
        function open(key: string): void { const i = root.items.find(i => i.key === key); if (i) root.press(i, false, Hyprland.focusedMonitor.name) }
        function apps(): void { root.appsOpen ? root.appsOpen = false : root.showApps(Hyprland.focusedMonitor.name) }
        function always(): void { modeFile.setText("always\n"); modeFile.reload() }
        function auto(): void { modeFile.setText("auto\n"); modeFile.reload() }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors.bottom: true
            implicitWidth: Math.min(modelData.width, 1000)
            implicitHeight: root.barH + root.edge + (root.peak - root.base) + 60
            color: "transparent"
            exclusionMode: root.always ? ExclusionMode.Normal : ExclusionMode.Ignore
            exclusiveZone: root.always ? root.barH + root.edge : 0
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "dock"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // ---------------- when to show
            readonly property var ws: { const m = Hyprland.monitorFor(modelData); return m ? m.activeWorkspace : null }
            readonly property bool bare: !!ws && ws.toplevels.values.length === 0
            property bool summoned: false
            readonly property bool up: root.always || summoned
            readonly property real travel: root.barH + root.edge + 12     // fully up to fully hidden
            property real shown: up ? 1 : bare ? (12 + root.glimpse) / travel : 0
            Behavior on shown { NumberAnimation { duration: win.up ? 420 : 300; easing.type: win.up ? Easing.OutQuint : Easing.InOutCubic } }
            Timer { interval: 90; running: area.containsMouse && !win.summoned; onTriggered: win.summoned = true }
            Timer { interval: 450; running: !area.containsMouse && win.summoned; onTriggered: win.summoned = false }

            // ---------------- magnification: the point under the pointer never moves, everything else flows around it
            property real px: width / 2
            property real swell: area.containsMouse && shown > 0.6 ? 1 : 0
            Behavior on swell { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            readonly property var rest: {
                const w = root.items.map(i => i.sep ? 3 : root.base)
                const total = w.reduce((a, b) => a + b, 0) + root.gap * (w.length - 1)
                const x = []; let at = (width - total) / 2
                for (const v of w) { x.push(at); at += v + root.gap }
                return { w: w, x: x, left: (width - total) / 2, right: (width + total) / 2 }
            }
            readonly property var live: {
                const r = rest, n = r.w.length, size = [], x = []
                for (let i = 0; i < n; i++) {
                    const d = Math.min(1, Math.abs(px - (r.x[i] + r.w[i] / 2)) / root.reach)
                    size.push(root.items[i].sep ? r.w[i] : root.base + (root.peak - root.base) * swell * 0.5 * (1 + Math.cos(Math.PI * d)))
                }
                // where the pointer's resting spot lands once the icons have grown
                const p = Math.max(r.left, Math.min(r.right, px))
                let grown = 0
                for (let i = 0; i < n; i++) {
                    if (p >= r.x[i] + r.w[i]) { grown += size[i] + Math.min(root.gap, p - r.x[i] - r.w[i]) }
                    else { grown += Math.max(0, p - r.x[i]) / r.w[i] * size[i]; break }
                }
                let at = p - grown
                const left = at
                for (let i = 0; i < n; i++) { x.push(at); at += size[i] + root.gap }
                return { size: size, x: x, left: left, right: at - root.gap }
            }
            readonly property int hot: {
                if (!area.containsMouse || shown < 0.6) return -1
                for (let i = 0; i < rest.x.length; i++)
                    if (px >= rest.x[i] - root.gap / 2 && px < rest.x[i] + rest.w[i] + root.gap / 2) return root.items[i].sep ? -1 : i
                return -1
            }

            // only the dock takes the pointer; hidden, that is a thin strip on the screen edge
            mask: Region { item: area }
            MouseArea {
                id: area
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                width: (win.rest.right - win.rest.left) + root.pad * 2 + (win.up ? (root.peak - root.base) * 2 : 0)
                height: win.up ? root.barH + root.edge + (root.peak - root.base) * win.swell : win.bare ? root.glimpse + 3 : 3
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: win.hot >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPositionChanged: m => win.px = x + m.x
                onEntered: win.px = x + mouseX
                onClicked: m => { if (win.hot >= 0) icons.itemAt(win.hot).press(m.button === Qt.MiddleButton) }
            }

            Item {
                id: dock
                width: parent.width; height: parent.height
                y: (1 - win.shown) * win.travel
                opacity: Math.min(1, win.shown * 5)
                visible: win.shown > 0.005

                RectangularShadow {
                    anchors.fill: glass; radius: glass.radius; blur: 26; offset.y: 6; color: "#46000000"
                }
                Rectangle {
                    id: glass
                    x: win.live.left - root.pad - 3
                    width: win.live.right - win.live.left + root.pad * 2 + 6
                    height: root.barH
                    y: dock.height - root.edge - height
                    radius: 23
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#7a2b3948" }
                        GradientStop { position: 1; color: "#8c0f161d" }
                    }
                    border { width: 1; color: "#38ffffff" }
                }

                Repeater {
                    id: icons
                    model: ScriptModel { values: root.items; objectProp: "key" }
                    Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool sep: !!modelData.sep
                        readonly property var wins: root.windowsOf(modelData)
                        readonly property bool active: wins.some(w => w.activated)
                        readonly property real s: win.live.size[index] || root.base
                        property int before: -1            // windows open when we launched; -1 = not launching
                        x: win.live.x[index] || 0
                        width: s; height: sep ? root.base : s
                        y: glass.y + root.pad + root.base - height

                        function press(fresh) {
                            const n = wins.length
                            if (root.press(modelData, fresh, win.modelData.name)) { before = n; giveUp.restart() }
                        }
                        onWinsChanged: if (before >= 0 && wins.length > before) before = -1
                        Timer { id: giveUp; interval: 7000; onTriggered: cell.before = -1 }

                        Rectangle {
                            visible: cell.sep
                            anchors.centerIn: parent
                            width: 1; height: root.base * 0.8; color: "#40ffffff"
                        }

                        Item {
                            id: body
                            visible: !cell.sep
                            width: parent.width; height: parent.height
                            transformOrigin: Item.Bottom
                            NumberAnimation on scale { from: 0.3; to: 1; duration: 380; easing.type: Easing.OutBack }
                            SequentialAnimation {
                                running: cell.before >= 0
                                alwaysRunToEnd: true
                                loops: Animation.Infinite
                                NumberAnimation { target: body; property: "y"; to: -26; duration: 290; easing.type: Easing.OutQuad }
                                NumberAnimation { target: body; property: "y"; to: 0; duration: 290; easing.type: Easing.InQuad }
                            }

                            RectangularShadow { anchors.fill: tile; radius: tile.radius; blur: 9; offset.y: 2; color: "#48000000" }
                            ClippingRectangle {
                                id: tile
                                anchors.fill: parent
                                radius: width * 0.235
                                color: "transparent"
                                Rectangle {
                                    anchors.fill: parent
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: cell.modelData.top || "transparent" }
                                        GradientStop { position: 1; color: cell.modelData.bottom || "transparent" }
                                    }
                                }
                                Image {
                                    anchors.centerIn: parent
                                    width: parent.width * (cell.modelData.fill || 0); height: width
                                    source: cell.modelData.icon ? (cell.modelData.icon.startsWith("/") ? "file://" : "") + cell.modelData.icon : ""
                                    sourceSize: Qt.size(256, 256)
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true; mipmap: true; asynchronous: true
                                }
                                Text {
                                    visible: cell.modelData.key === "terminal"
                                    x: parent.width * 0.16; y: parent.height * 0.13
                                    text: ">_"; color: "#f4f7fa"
                                    font { family: "JetBrainsMono Nerd Font"; weight: Font.Bold; pixelSize: Math.max(1, cell.s * 0.34) }
                                }
                                Row {
                                    visible: cell.modelData.key === "apps"
                                    anchors.centerIn: parent
                                    spacing: cell.s * 0.09
                                    Repeater {
                                        model: 3
                                        Rectangle { width: cell.s * 0.13; height: width; radius: width / 2; color: "#f4f7fa" }
                                    }
                                }
                                Rectangle {
                                    anchors.fill: parent; color: "#000000"
                                    opacity: win.hot === cell.index && area.pressed ? 0.35 : 0
                                    Behavior on opacity { NumberAnimation { duration: 90 } }
                                }
                            }
                            Rectangle { anchors.fill: tile; radius: tile.radius; color: "transparent"; border { width: 1; color: "#2effffff" } }
                        }

                        // open-app mark: a dot, longer for the app in use
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height + 5
                            height: 4; radius: 2
                            width: cell.active ? 14 : 4
                            color: cell.active ? root.accent : "#c8ffffff"
                            opacity: cell.wins.length ? 1 : 0
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 260 } }
                            Behavior on opacity { NumberAnimation { duration: 260 } }
                        }
                    }
                }

                // name bubble
                Item {
                    id: tip
                    property int at: 0
                    Connections { target: win; function onHotChanged() { if (win.hot >= 0) tip.at = win.hot } }
                    readonly property bool on: win.hot >= 0
                    x: (win.live.x[at] || 0) + (win.live.size[at] || 0) / 2
                    y: glass.y + root.pad + root.base - (win.live.size[at] || root.base) - 14
                    opacity: on ? 1 : 0
                    scale: on ? 1 : 0.7
                    transformOrigin: Item.Bottom
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                    Rectangle {
                        width: 10; height: 10; rotation: 45; color: "#f01a232c"
                        x: -5; y: -6
                    }
                    Rectangle {
                        width: label.implicitWidth + 24; height: 29; radius: 9
                        x: -width / 2; y: -height
                        color: "#f01a232c"
                        border { width: 1; color: "#2effffff" }
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: root.items[tip.at] ? root.items[tip.at].name || "" : ""
                            color: "#f2f6fa"
                            font { family: "Adwaita Sans"; pixelSize: 13; weight: Font.Medium }
                        }
                    }
                }
            }
        }
    }
}
