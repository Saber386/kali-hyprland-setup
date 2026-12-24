local mainMod = "SUPER"
-- Core shortcuts
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("pkill -x rofi || rofi -show drun"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("brave-browser"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("thunar"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))

-- Custom features
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("qs -c controlpanel ipc call panel toggle"))   -- control panel
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("~/.local/bin/media-popup-toggle"))
hl.bind(mainMod .. " + U", hl.dsp.exec_cmd("~/.local/bin/ram-popup"))              -- RAM usage popup
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("~/.local/bin/waybar-theme-switcher"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("qs -p /home/saber/.config/quickshell/hyprquickpaper"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.local/bin/rofi-clip"))

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,
        hl.dsp.window.move({workspace = i}))
end

-- Directional focus
hl.bind(mainMod .. " + LEFT", hl.dsp.focus({direction = "left"}))
hl.bind(mainMod .. " + RIGHT", hl.dsp.focus({direction = "right"}))
hl.bind(mainMod .. " + UP", hl.dsp.focus({direction = "up"}))
hl.bind(mainMod .. " + DOWN", hl.dsp.focus({direction = "down"}))

-- Move focused window to the monitor on the left / right
hl.bind(mainMod .. " + SHIFT + LEFT", hl.dsp.window.move({monitor = "l"}))
hl.bind(mainMod .. " + SHIFT + RIGHT", hl.dsp.window.move({monitor = "r"}))

-- Jump focus between screens; add SHIFT to send the whole workspace across
hl.bind(mainMod .. " + CTRL + LEFT", hl.dsp.focus({monitor = "l"}))
hl.bind(mainMod .. " + CTRL + RIGHT", hl.dsp.focus({monitor = "r"}))
hl.bind(mainMod .. " + CTRL + SHIFT + LEFT", hl.dsp.workspace.move({monitor = "l"}))
hl.bind(mainMod .. " + CTRL + SHIFT + RIGHT", hl.dsp.workspace.move({monitor = "r"}))

-- Volume
hl.bind(mainMod .. " + F1",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind(mainMod .. " + F2",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
hl.bind(mainMod .. " + F3",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"))

-- Brightness
hl.bind(mainMod .. " + F4",
    hl.dsp.exec_cmd("brightnessctl set 5%-"))
hl.bind(mainMod .. " + F5",
    hl.dsp.exec_cmd("brightnessctl set 5%+"))

-- External monitor brightness over DDC/CI (flock drops key repeats while the slow I2C write runs)
local ddc = "flock -n $XDG_RUNTIME_DIR/ddc.lock ddcutil setvcp 10 "
hl.bind(mainMod .. " + SHIFT + F4", hl.dsp.exec_cmd(ddc .. "- 10"))
hl.bind(mainMod .. " + SHIFT + F5", hl.dsp.exec_cmd(ddc .. "+ 10"))

-- Radios
hl.bind(mainMod .. " + F6", hl.dsp.exec_cmd("~/.local/bin/radio-toggle wifi"))
hl.bind(mainMod .. " + F7", hl.dsp.exec_cmd("~/.local/bin/radio-toggle bluetooth"))

-- Screenshots
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.local/bin/screenshot region"))

hl.bind(mainMod .. " + SHIFT + C",
    hl.dsp.exec_cmd("sh -c 'grim -g \"$(slurp)\" - | wl-copy'"))

-- Logout menu
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("wlogout -b 5 -c 12 -r 12 -L 140 -R 140 -T 330 -B 330"))

-- Network and Bluetooth
hl.bind(mainMod .. " + SHIFT + W",
    hl.dsp.exec_cmd("nm-connection-editor"))
hl.bind(mainMod .. " + SHIFT + B",
    hl.dsp.exec_cmd("blueman-manager"))

-- Wi-Fi / Bluetooth orbit cards (same key again closes; the other one replaces it)
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("~/.local/bin/net-popup wifi"))

-- Wallpaper: next / previous / random (animated)
hl.bind(mainMod .. " + ALT + RIGHT", hl.dsp.exec_cmd("~/.local/bin/wallpaper-cycle next"))
hl.bind(mainMod .. " + ALT + LEFT", hl.dsp.exec_cmd("~/.local/bin/wallpaper-cycle prev"))
hl.bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd("~/.local/bin/wallpaper-cycle random"))


-- Window switching
hl.bind("ALT + TAB", hl.dsp.window.cycle_next())
hl.bind("ALT + SHIFT + TAB", hl.dsp.window.cycle_next({ next = false }))

-- New (free combos): wallpaper tools
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd("~/.local/bin/wallpaper-pick"))          -- pick wallpaper (rofi)
hl.bind(mainMod .. " + ALT + V", hl.dsp.exec_cmd("~/.local/bin/wallpaper-video-toggle"))  -- still <-> video wallpaper
hl.bind(mainMod .. " + PERIOD", hl.dsp.exec_cmd("~/.local/bin/rofi-emoji"))   -- emoji picker (new, free combo)

-- Screenshots: all copy to the clipboard too, so Ctrl+V pastes immediately
hl.bind("PRINT", hl.dsp.exec_cmd("~/.local/bin/screenshot full"))                          -- whole screen
hl.bind(mainMod .. " + ALT + S", hl.dsp.exec_cmd("~/.local/bin/screenshot annotate"))   -- region -> swappy

-- Serpantinum trial: panic/restore (stops trial, brings back Waybar + notifications)
hl.bind(mainMod .. " + CTRL + SHIFT + R", hl.dsp.exec_cmd("~/trial/stop-trial.sh"))
hl.bind(mainMod .. " + ALT + N", hl.dsp.exec_cmd("~/.local/bin/snow-toggle"))   -- toggle live snow overlay
hl.bind(mainMod .. " + ALT + EQUAL", hl.dsp.exec_cmd("~/.local/bin/snow-toggle up"))     -- more snow
hl.bind(mainMod .. " + ALT + MINUS", hl.dsp.exec_cmd("~/.local/bin/snow-toggle down"))   -- less snow

-- Screen recording toggle (same key stops): region / full screen
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("~/.local/bin/screenrecord region"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("~/.local/bin/screenrecord full"))
