// Phone-style control panel. Hover or click the Waybar button (top right), or SUPER+A.
// Layout: "top" (drop-down) or "side" (full-height sheet), set in the file ./mode
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

ShellRoot {
    id: root
    property bool open: false
    property bool pinned: false        // click/key opened: stays until dismissed
    property bool armed: true          // hover may open again only after the pointer left the button
    property string screenName: ""
    property string mode: modeFile.text().trim() === "side" ? "side" : "top"
    property var st: ({})
    property date now: new Date()

    // winter cabin: midnight glass, snow text, fireplace amber for "on", ice blue for sound
    readonly property color bg: "#111a2e"
    readonly property color fg: "#eef4ff"
    readonly property color ice: "#a9d6ff"
    readonly property color ember: "#ffc48a"
    readonly property color ink: "#2b1b12"
    readonly property Gradient warm: Gradient {
        GradientStop { position: 0.0; color: "#ffdcae" }
        GradientStop { position: 1.0; color: "#f6a878" }
    }
    readonly property Gradient frost: Gradient {
        GradientStop { position: 0.0; color: "#eaf6ff" }
        GradientStop { position: 1.0; color: "#9fcbf5" }
    }
    function a(c, o) { return Qt.rgba(c.r, c.g, c.b, o) }

    function show(screen, pin) { screenName = screen; pinned = pin; open = true; poll.running = true }
    function hide() { open = false; pinned = false; armed = false }
    function toggle() {
        if (open) hide()
        else show(Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : Quickshell.screens[0].name, true)
    }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); refresh.restart() }
    // for tools that need the screen (region select, menus): get out of the way first
    function runClosed(cmd) { hide(); Quickshell.execDetached(["sh", "-c", "sleep 0.35; " + cmd]) }

    FileView { id: modeFile; path: Quickshell.shellPath("mode"); watchChanges: true; onFileChanged: reload(); printErrors: false }
    Process {
        id: poll
        command: [Quickshell.shellPath("status.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) }
                root.st = o
            }
        }
    }
    Timer { interval: 2000; repeat: true; running: root.open; onTriggered: { poll.running = true; root.now = new Date() } }
    Timer { id: refresh; interval: 500; onTriggered: poll.running = true }
    onOpenChanged: if (open) now = new Date()

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    IpcHandler {
        target: "panel"
        function toggle(): void { root.toggle() }
        function close(): void { root.hide() }
        function openOn(screen: string): void { root.show(screen, true) }
    }

    // ---------------- invisible hover/click target over the Waybar button
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; right: true }
            margins { top: 8; right: 14 }
            implicitWidth: 48; implicitHeight: 40
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "controlpanel-trigger"
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: if (root.armed) hoverDelay.restart()
                onExited: { hoverDelay.stop(); root.armed = true }
                onClicked: { hoverDelay.stop(); root.show(modelData.name, true) }
                Timer { id: hoverDelay; interval: 220; onTriggered: root.show(modelData.name, false) }
            }
        }
    }

    // ---------------- the panel
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool mine: root.open && root.screenName === modelData.name
            readonly property bool side: root.mode === "side"
            property real shown: mine ? 1 : 0
            Behavior on shown { NumberAnimation { duration: 460; easing.type: Easing.OutQuint } }

            screen: modelData
            visible: mine || shown > 0.01
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "controlpanel"
            WlrLayershell.keyboardFocus: mine && root.pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            MouseArea { anchors.fill: parent; onClicked: root.hide() }
            Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: root.hide() }

            // same spot as the trigger: click pins a hover-opened panel, or closes a pinned one
            Item {
                anchors { top: parent.top; right: parent.right; topMargin: 8; rightMargin: 14 }
                width: 48; height: 40
                HoverHandler { id: onButton; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.pinned ? root.hide() : (root.pinned = true) }
            }
            // hover-opened panels close once the pointer wanders off
            Timer {
                interval: 700
                running: win.mine && !root.pinned && !onButton.hovered && !onCard.hovered
                onTriggered: root.hide()
            }

            Rectangle {
                id: card
                readonly property real pad: 16
                width: 390
                height: win.side ? parent.height : Math.min(body.implicitHeight + pad * 2, parent.height - 68)
                x: parent.width - width - (win.side ? 0 : 14) + (win.side ? (1 - win.shown) * width : 0)
                y: win.side ? 0 : 56 - (1 - win.shown) * 24
                opacity: win.side ? 1 : win.shown
                transformOrigin: Item.TopRight
                scale: win.side ? 1 : 0.94 + 0.06 * win.shown
                radius: 30
                topRightRadius: win.side ? 0 : 30
                bottomRightRadius: win.side ? 0 : 30
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.a("#1d2c4a", 0.84) }
                    GradientStop { position: 0.55; color: root.a(root.bg, 0.82) }
                    GradientStop { position: 1.0; color: root.a("#2a1f2e", 0.86) }
                }
                border.width: 1; border.color: root.a(root.ice, 0.28)
                HoverHandler { id: onCard }
                MouseArea { anchors.fill: parent }   // swallow clicks on empty space
                Item {
                    anchors.fill: parent; anchors.margins: 14; clip: true
                    Repeater {
                        model: 22
                        Rectangle {
                            id: flake
                            required property int index
                            readonly property real base: (index * 67 % 101) / 101 * parent.width
                            property real t: 0
                            width: 2 + index % 3; height: width; radius: width / 2
                            color: root.fg; opacity: 0.12 + (index % 4) * 0.06
                            x: base + Math.sin((t * 2 + index) * Math.PI) * 9
                            y: ((t + (index * 37 % 97) / 97) % 1) * parent.height
                            NumberAnimation on t { from: 0; to: 1; duration: 11000 + (flake.index % 5) * 2600; loops: Animation.Infinite; running: win.visible }
                        }
                    }
                }

                Flickable {
                    id: flick
                    anchors.fill: parent; anchors.margins: card.pad
                    contentHeight: body.implicitHeight
                    clip: true; boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: body
                        width: flick.width
                        spacing: 12

                        // greeting
                        Label {
                            Layout.leftMargin: 8; Layout.bottomMargin: -8
                            readonly property int h: root.now.getHours()
                            text: "󰜗  " + (h < 5 ? "Quiet winter night" : h < 12 ? "Frosty morning" : h < 17 ? "Crisp afternoon" : "Cozy evening")
                            color: root.ice; font.pixelSize: 12
                        }

                        // header
                        RowLayout {
                            Layout.leftMargin: 8
                            spacing: 8
                            Label { text: Qt.formatTime(root.now, "HH:mm"); font.pixelSize: 30; font.bold: true }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 0
                                Label { Layout.fillWidth: true; elide: Text.ElideRight; text: Qt.formatDate(root.now, "ddd, d MMM") }
                                Label { visible: !!root.st.bat; text: (root.st.batst === "Charging" ? "󰂄 " : "󰁹 ") + root.st.bat + "%"; opacity: 0.6; font.pixelSize: 11 }
                            }
                            Round { size: 34; icon: "󰏘"; onTap: root.runClosed("nwg-look") }
                            Round { size: 34; icon: "󰐥"; onTap: root.runClosed("wlogout -b 5 -c 12 -r 12 -L 140 -R 140 -T 330 -B 330") }
                            Round { size: 34; icon: "󰒓"; onTap: root.runClosed("nm-connection-editor") }
                        }

                        // Wi-Fi / Bluetooth
                        RowLayout {
                            spacing: 12
                            Pill {
                                icon: root.st.wifi === "1" ? "󰖩" : "󰖪"; title: "Wi-Fi"
                                sub: root.st.wifi !== "1" ? "Off" : (root.st.ssid || "Not connected")
                                active: root.st.wifi === "1"
                                onTap: root.run("~/.local/bin/radio-toggle wifi")
                                onMore: root.runClosed("~/.local/bin/net-popup wifi")
                            }
                            Pill {
                                icon: root.st.bt === "1" ? "󰂯" : "󰂲"; title: "Bluetooth"
                                sub: root.st.bt !== "1" ? "Off" : (root.st.btdev || "On")
                                active: root.st.bt === "1"
                                onTap: root.run("~/.local/bin/radio-toggle bluetooth")
                                onMore: root.runClosed("~/.local/bin/net-popup bluetooth")
                            }
                        }

                        // round toggles
                        Box {
                            implicitHeight: toggles.implicitHeight + 28
                            GridLayout {
                                id: toggles
                                anchors.centerIn: parent
                                width: parent.width - 16
                                columns: 4; rowSpacing: 12; columnSpacing: 0
                                Toggle { icon: "󰂛"; name: "Silent"; active: root.st.dnd === "1"; onTap: root.run("swaync-client -d -sw") }
                                Toggle { icon: "󰀝"; name: "Airplane"; active: root.st.air === "1"; onTap: root.run(root.st.air === "1" ? "rfkill unblock all" : "rfkill block all") }
                                Toggle {
                                    readonly property var src: Pipewire.defaultAudioSource
                                    active: !!src && !!src.audio && src.audio.muted
                                    icon: active ? "󰍭" : "󰍬"; name: "Mic off"
                                    onTap: if (src && src.audio) src.audio.muted = !src.audio.muted
                                }
                                Toggle { icon: "󰅶"; name: "Awake"; active: root.st.awake === "1"; onTap: root.run(root.st.awake === "1" ? "setsid -f hypridle >/dev/null 2>&1" : "pkill -x hypridle") }
                                Toggle { icon: "󰹑"; name: "Capture"; onTap: root.runClosed("~/.local/bin/screenshot region") }
                                Toggle { icon: "󰻃"; name: "Record"; active: root.st.rec === "1"; onTap: root.runClosed("~/.local/bin/screenrecord region") }
                                Toggle { icon: "󰜗"; name: "Snow"; active: root.st.snow === "1"; onTap: root.run("~/.local/bin/snow-toggle") }
                                Toggle { visible: root.st.nightok === "1"; icon: "󰖔"; name: "Night"; active: root.st.night === "1"; onTap: root.run(root.st.night === "1" ? "pkill -x hyprsunset" : "setsid -f hyprsunset -t 4500 >/dev/null 2>&1") }
                                Toggle { visible: root.st.nightok !== "1"; icon: "󰈊"; name: "Picker"; onTap: root.runClosed("hyprpicker -a") }
                            }
                        }

                        // sliders
                        RowLayout {
                            spacing: 12
                            Slide {
                                icon: "󰃠"
                                fill: root.warm
                                value: (parseInt(root.st.bright) || 0) / 100
                                onMoved: v => {
                                    const p = Math.max(1, Math.round(v * 100))
                                    root.st = Object.assign({}, root.st, { bright: String(p) })
                                    Quickshell.execDetached(["brightnessctl", "-q", "set", p + "%"])
                                }
                            }
                            Round { size: 54; icon: "󰸉"; onTap: root.runClosed("~/.local/bin/wallpaper-pick") }
                        }
                        RowLayout {
                            spacing: 12
                            readonly property var sink: Pipewire.defaultAudioSink
                            id: vol
                            Slide {
                                icon: "󰝚"
                                value: vol.sink && vol.sink.audio ? vol.sink.audio.volume : 0
                                onMoved: v => { if (vol.sink && vol.sink.audio) vol.sink.audio.volume = v }
                            }
                            Round {
                                size: 54
                                active: !!vol.sink && !!vol.sink.audio && !vol.sink.audio.muted
                                icon: active ? "󰕾" : "󰝟"
                                onTap: if (vol.sink && vol.sink.audio) vol.sink.audio.muted = !vol.sink.audio.muted
                            }
                        }

                        // media
                        Box {
                            id: media
                            implicitHeight: 76
                            readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 22; anchors.rightMargin: 14
                                spacing: 6
                                Label { text: "󰝚"; font.pixelSize: 20 }
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.leftMargin: 6; spacing: 1
                                    Label { Layout.fillWidth: true; elide: Text.ElideRight; text: media.player ? (media.player.trackTitle || media.player.identity) : "Nothing playing" }
                                    Label { Layout.fillWidth: true; elide: Text.ElideRight; visible: text !== ""; text: media.player ? (media.player.trackArtist || "") : ""; opacity: 0.6; font.pixelSize: 11 }
                                }
                                Round { visible: !!media.player; size: 34; icon: "󰒮"; onTap: media.player.previous() }
                                Round { visible: !!media.player; size: 40; active: true; icon: media.player && media.player.isPlaying ? "󰏤" : "󰐊"; onTap: media.player.togglePlaying() }
                                Round { visible: !!media.player; size: 34; icon: "󰒭"; onTap: media.player.next() }
                            }
                        }

                        // shortcuts
                        GridLayout {
                            columns: 2; rowSpacing: 12; columnSpacing: 12
                            Pill { icon: "󰅍"; title: "Clipboard"; sub: "Last copies"; onTap: root.runClosed("~/.local/bin/rofi-clip") }
                            Pill { icon: "󰌾"; title: "Lock"; sub: "Lock screen"; onTap: root.runClosed("hyprlock") }
                            Pill { icon: "󰓃"; title: "Sound"; sub: "Outputs"; onTap: root.runClosed("pavucontrol") }
                            Pill { icon: "󰓅"; title: "Monitor"; sub: "CPU and RAM"; onTap: root.runClosed("kitty btop") }
                        }
                    }
                }
            }
        }
    }

    // ---------------- building blocks
    component Label: Text {
        color: root.fg
        font.family: "JetBrainsMono Nerd Font Propo"; font.pixelSize: 13; font.weight: Font.DemiBold
    }
    component Box: Rectangle {
        Layout.fillWidth: true
        radius: 30
        color: root.a(root.ice, 0.08)
        border.width: 1; border.color: root.a(root.ice, 0.13)
    }
    component Round: Rectangle {
        id: r
        property string icon
        property bool active: false
        property real size: 48
        signal tap()
        implicitWidth: size; implicitHeight: size; radius: size / 2
        Layout.preferredWidth: size; Layout.preferredHeight: size
        color: active ? "white" : root.a(root.ice, m.containsMouse ? 0.28 : 0.14)
        gradient: active ? root.warm : null
        scale: m.pressed ? 0.92 : m.containsMouse ? 1.07 : 1
        Behavior on color { ColorAnimation { duration: 260 } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Label { anchors.centerIn: parent; text: r.icon; color: r.active ? root.ink : root.fg; font.pixelSize: r.size * 0.42 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.tap() }
    }
    component Toggle: ColumnLayout {
        id: t
        property string icon
        property string name
        property bool active: false
        signal tap()
        Layout.fillWidth: true; Layout.preferredWidth: 1
        spacing: 4
        Round { Layout.alignment: Qt.AlignHCenter; size: 50; icon: t.icon; active: t.active; onTap: t.tap() }
        Label { Layout.alignment: Qt.AlignHCenter; text: t.name; font.pixelSize: 10; opacity: 0.7 }
    }
    component Pill: Box {
        id: p
        property string icon
        property string title
        property string sub
        property bool active: false
        signal tap()
        signal more()
        Layout.preferredWidth: 1
        implicitHeight: 68
        color: root.a(root.ice, m.containsMouse ? 0.17 : 0.08)
        Behavior on color { ColorAnimation { duration: 260 } }
        MouseArea {
            id: m
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => e.button === Qt.RightButton ? p.more() : p.tap()
        }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 12
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 46; Layout.preferredHeight: 46; radius: 23
                color: p.active ? "white" : root.a(root.ice, 0.14)
                gradient: p.active ? root.warm : null
                Label { anchors.centerIn: parent; text: p.icon; font.pixelSize: 20; color: p.active ? root.ink : root.fg }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                Label { Layout.fillWidth: true; text: p.title; elide: Text.ElideRight }
                Label { Layout.fillWidth: true; text: p.sub; elide: Text.ElideRight; font.pixelSize: 10; opacity: 0.6 }
            }
        }
    }
    component Slide: Rectangle {
        id: s
        property string icon
        property real value: 0
        property Gradient fill: root.frost
        signal moved(real v)
        Layout.fillWidth: true
        implicitHeight: 54; radius: 27
        color: root.a(root.ice, 0.14)
        // fill keeps at least a full round end so the icon always sits on it
        Rectangle {
            height: parent.height; radius: 27
            width: height + (parent.width - height) * Math.max(0, Math.min(1, s.value))
            gradient: s.fill
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
        Label { x: 18; anchors.verticalCenter: parent.verticalCenter; text: s.icon; color: root.ink; font.pixelSize: 20 }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
            function set(x) { s.moved(Math.max(0, Math.min(1, (x - height / 2) / (width - height)))) }
            onPressed: e => set(e.x)
            onPositionChanged: e => set(e.x)
            onWheel: e => s.moved(Math.max(0, Math.min(1, s.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
}
