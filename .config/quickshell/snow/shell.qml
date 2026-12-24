// Live snow overlay: GPU particles, three depth layers, click-through, above all windows.
// Pauses on battery and behind fullscreen windows.
import QtQuick
import QtQuick.Particles
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

ShellRoot {
    // intensity level 1..5 comes from snow-toggle (env SNOW_LEVEL); 3 is the default
    readonly property var factors: [0, 0.2, 0.4, 0.6, 0.85, 1.3]
    readonly property real k: factors[Math.max(1, Math.min(5, parseInt(Quickshell.env("SNOW_LEVEL") || "3")))]
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            // saves power: no snow on battery, or on a screen showing a fullscreen window
            readonly property var mon: Hyprland.monitorFor(modelData)
            readonly property bool paused: UPower.onBattery || !!(mon && mon.activeWorkspace && mon.activeWorkspace.hasFullscreen)
            visible: !paused
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "snow"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            ParticleSystem { id: ps; running: !win.paused }

            // one image particle group per depth layer
            component Layer: Item {
                id: lyr
                property real count: 100        // flakes alive at once
                property real fall: 80          // px/s
                property real size: 8
                property real sizeVar: 3
                property real alpha: 0.8
                property real drift: 30         // sideways wander (px/s)
                readonly property real life: (win.height + 80) / fall

                ImageParticle {
                    system: ps; groups: [lyr.objectName]
                    source: Qt.resolvedUrl("flake.png")
                    alpha: lyr.alpha; alphaVariation: 0.25
                    entryEffect: ImageParticle.None
                }
                Emitter {
                    system: ps; group: lyr.objectName
                    x: -60; y: -40; width: win.width + 120; height: 1
                    emitRate: lyr.count * k / lyr.life
                    lifeSpan: lyr.life * 1000
                    size: lyr.size; sizeVariation: lyr.sizeVar
                    velocity: AngleDirection { angle: 90; angleVariation: 8; magnitude: lyr.fall; magnitudeVariation: lyr.fall * 0.3 }
                }
                // pre-fill the screen at startup so snow is already falling
                Emitter {
                    id: pre
                    system: ps; group: lyr.objectName
                    x: 0; y: 0; width: win.width; height: win.height
                    enabled: false
                    lifeSpan: lyr.life * 1000
                    size: lyr.size; sizeVariation: lyr.sizeVar
                    velocity: AngleDirection { angle: 90; angleVariation: 8; magnitude: lyr.fall; magnitudeVariation: lyr.fall * 0.3 }
                    Component.onCompleted: burst(Math.round(lyr.count * k))
                }
                Wander { system: ps; groups: [lyr.objectName]; xVariance: lyr.drift; pace: lyr.drift * 4 }
            }

            Layer { objectName: "far";  count: 160; fall: 55;  size: 6;  sizeVar: 2;  alpha: 0.75; drift: 14 }
            Layer { objectName: "mid";  count: 110; fall: 95;  size: 11; sizeVar: 4;  alpha: 0.9;  drift: 28 }
            Layer { objectName: "near"; count: 28;  fall: 170; size: 26; sizeVar: 10; alpha: 0.7;  drift: 50 }
        }
    }
}
