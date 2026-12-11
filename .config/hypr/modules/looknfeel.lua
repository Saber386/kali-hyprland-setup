hl.config({
    general = {
        gaps_in = 5, gaps_out = 12, border_size = 2, layout = "dwindle",
        allow_tearing = false, resize_on_border = true,
        col = {
            active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
    },
    decoration = {
        rounding = 12,
        shadow = { enabled = true, range = 8, render_power = 3 },
        blur = { enabled = true, size = 5, passes = 2, new_optimizations = true, ignore_opacity = true, vibrancy = 0.15 },
    },
    dwindle = { preserve_split = true },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
    xwayland = { force_zero_scaling = true },
    cursor = { inactive_timeout = 5 },
})
