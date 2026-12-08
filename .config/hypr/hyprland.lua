-- https://wiki.hypr.land/configuring/
-- Lua only: Hyprland 0.57 dropped the hyprlang (*.conf) config.

require("monitors")
require("autostart")
require("binds")
require("input")
require("eyecandy")
require("rules")
require("layout")

require("workaround.reaper")

hl.config({
    misc = {
        -- enable_swallow = true,
        swallow_regex = "Alacritty",
    },
    binds = {
        movefocus_cycles_fullscreen = false,
    },
})
