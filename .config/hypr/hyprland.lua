-- Modular Hyprland (0.57+) config. Fallback: hyprland.fallback.conf (see CHANGELOG-REFURBISH.md)
local dir = os.getenv("HOME") .. "/.config/hypr/modules/"
for _, m in ipairs({ "monitors", "env", "autostart", "input", "looknfeel", "colors", "animations", "rules", "keybinds" }) do
    local ok, err = pcall(dofile, dir .. m .. ".lua")
    if not ok then
        hl.exec_cmd("notify-send -u critical 'Hyprland config' 'Module " .. m .. " failed: " .. tostring(err):gsub("'", "") .. "'")
    end
end
