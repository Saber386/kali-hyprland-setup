hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })
-- Media popup (position is set by ~/.local/bin/media-popup-toggle, which must keep working)
hl.window_rule({ name = "media-popup", match = { title = "^Media Popup$" },
    float = true, pin = true, size = "480 440", move = "(monitor_w-window_w)/2 48",
    rounding = 28, border_size = 0, animation = "slide top" })
-- Glass on bar / notifications
hl.layer_rule({ name = "waybar-blur", match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ name = "swaync-blur", match = { namespace = "swaync-.*" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "logout-blur", match = { namespace = "logout_dialog" }, blur = true, ignore_alpha = 0.1 })
hl.layer_rule({ name = "rofi-glass", match = { namespace = "rofi" }, blur = true, ignore_alpha = 0.25, animation = "popin 88%" })
hl.layer_rule({ name = "bar-popup", match = { namespace = "bar-popup" }, blur = true, ignore_alpha = 0.25, animation = "popin 88%" })
hl.layer_rule({ name = "controlpanel-blur", match = { namespace = "controlpanel" }, blur = true, ignore_alpha = 0.3, no_anim = true })
hl.layer_rule({ name = "dock-blur", match = { namespace = "dock" }, blur = true, ignore_alpha = 0.3, no_anim = true })
hl.layer_rule({ name = "launchpad-blur", match = { namespace = "launchpad" }, blur = true, ignore_alpha = 0.1, no_anim = true })
