-- https://github.com/hyprwm/Hyprland/issues/2278#issuecomment-1557212674

-- janky animations on XWayland
hl.window_rule({ match = { class = "REAPER", float = true }, no_anim = true })
-- The refocus bug isn't due to the element itself, but due to the tooltip which pops up when you
-- hover over an element or grab a fader. Don't focus the tooltip windows.
hl.window_rule({ match = { class = "REAPER", title = "^$" }, no_focus = true })
