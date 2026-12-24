-- Panel: 1920x1200, only 60/48 Hz modes, no VRR support (verified with hyprctl monitors)
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.07 })

-- Dual monitor: external on the LEFT, laptop on the RIGHT. The rule above stays as fallback for other screens.
-- External is scaled to 1920x1080 logical (slightly zoomed out); y = 22 centres it against the laptop's 1125 logical px.
hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "0x22", scale = 0.833333 })

-- Laptop panel: off while the lid is closed AND another screen is connected, on otherwise.
-- Checked on every load too, so a `hyprctl reload` with the lid shut does not wake the panel.
local function read(path)
    local f = io.open(path)
    if not f then return "" end
    local s = f:read("*a")
    f:close()
    return s
end

local function external_connected()
    for card = 0, 2 do
        for _, c in ipairs({ "HDMI-A-1", "DP-1", "DP-2", "DP-3", "DP-4" }) do
            if read("/sys/class/drm/card" .. card .. "-" .. c .. "/status"):match("^connected") then return true end
        end
    end
    return false
end

local function laptop_panel(closed)
    if closed == nil then closed = read("/proc/acpi/button/lid/LID/state"):match("closed") ~= nil end
    if closed and external_connected() then
        hl.monitor({ output = "eDP-1", disabled = true })
    else
        hl.monitor({ output = "eDP-1", mode = "preferred", position = "1920x0", scale = 1.066667, disabled = false })
    end
end

laptop_panel()
hl.bind("switch:on:Lid Switch", function() laptop_panel(true) end, { locked = true })
hl.bind("switch:off:Lid Switch", function() laptop_panel(false) end, { locked = true })
-- Unplugging the external screen with the lid shut must bring the panel back.
hl.on("monitor.removed", function(m)
    if m.name ~= "eDP-1" then hl.timer(function() laptop_panel() end, { timeout = 500, type = "oneshot" }) end
end)

-- Workspaces: 1-5 on the laptop, 6-10 on the external (they fall back to the laptop when unplugged)
for i = 1, 10 do
    hl.workspace_rule({ workspace = tostring(i), monitor = i <= 5 and "eDP-1" or "HDMI-A-1", default = i == 1 or i == 6 })
end
