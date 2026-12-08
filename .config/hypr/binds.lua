-- https://wiki.hypr.land/configuring/core/binds/
-- https://wiki.hypr.land/configuring/core/dispatchers/
local mainMod = "SUPER"
local exec = hl.dsp.exec_cmd

-- Lid close: logind suspends (ignored when docked), hypridle before_sleep_cmd locks via Noctalia.
-- Docked at home: kanshi turns the laptop panel off while the lid is closed (profiles in
-- nixos/modules/home/desktop/kanshi.nix). Other profiles are left alone.
hl.bind("switch:on:Lid Switch", exec([[kanshictl status | grep -q '"thinkpad-home"' && kanshictl switch thinkpad-home-lid-closed]]), { locked = true })
hl.bind("switch:off:Lid Switch", exec([[kanshictl status | grep -q '"thinkpad-home-lid-closed"' && kanshictl switch thinkpad-home]]), { locked = true })

hl.bind(mainMod .. " + Return", exec("alacritty"))
hl.bind(mainMod .. " + D", exec("noctalia msg panel-open launcher"))
hl.bind(mainMod .. " + SHIFT + D", exec("list-keybinds"))

hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + W", hl.dsp.layout("togglesplit")) -- dwindle

hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.window.close())

hl.bind(mainMod .. " + CTRL + S", exec([[slurp | grim -g - media/pics/screenshot/$(date +'screenshot_%Y-%m-%d-%H%M%S.png')]]))

hl.bind(mainMod .. " + ALT + E", hl.dsp.exit())
hl.bind(mainMod .. " + ALT + L", exec("noctalia msg session lock"))
hl.bind(mainMod .. " + ALT + S", exec("noctalia msg session lock-and-suspend"), { locked = true })

-- Move focus
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
-- move window
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))
-- master layout controls
hl.bind(mainMod .. " + M", hl.dsp.layout("swapwithmaster master"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.layout("addmaster"))
hl.bind(mainMod .. " + CTRL + M", hl.dsp.layout("removemaster"))

-- mainMod + [0-9]: switch workspace, with SHIFT: move active window there
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- move workspace
hl.bind(mainMod .. " + left", hl.dsp.workspace.move({ monitor = "l" }))
hl.bind(mainMod .. " + right", hl.dsp.workspace.move({ monitor = "r" }))

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- resize submap, escape leaves it
hl.bind(mainMod .. " + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    local function resize(x, y)
        return hl.dsp.window.resize({ x = x, y = y, relative = true })
    end
    hl.bind("L", resize(10, 0), { repeating = true })
    hl.bind("H", resize(-10, 0), { repeating = true })
    hl.bind("K", resize(0, -10), { repeating = true })
    hl.bind("J", resize(0, 10), { repeating = true })
    hl.bind("SHIFT + L", resize(50, 0), { repeating = true })
    hl.bind("SHIFT + H", resize(-50, 0), { repeating = true })
    hl.bind("SHIFT + K", resize(0, -50), { repeating = true })
    hl.bind("SHIFT + J", resize(0, 50), { repeating = true })

    hl.bind("escape", hl.dsp.submap("reset"))
end)

hl.bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true, locked = true })
hl.bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
-- via Noctalia (backlight + DDC/CI): plain = focused monitor, SHIFT = all monitors
hl.bind("XF86MonBrightnessDown", exec("noctalia msg brightness-down current 10%"))
hl.bind("XF86MonBrightnessUp", exec("noctalia msg brightness-up current 10%"))
hl.bind("SHIFT + XF86MonBrightnessDown", exec("noctalia msg brightness-down all 10%"))
hl.bind("SHIFT + XF86MonBrightnessUp", exec("noctalia msg brightness-up all 10%"))

-- Swallow bare Super presses only while a remote desktop window (TeamViewer, Remmina)
-- is focused: otherwise it forwards a lone Win to the remote Windows on every mainMod
-- bind and opens the Start menu. Hyprland still tracks the modifier, so mainMod binds work.
local remoteDesktop = { ["TeamViewer"] = true, ["org.remmina.Remmina"] = true }
local superBinds = {}
for _, keys in ipairs({ "Super_L", "SUPER + Super_L", "Super_R", "SUPER + Super_R" }) do
    table.insert(superBinds, hl.bind(keys, exec("true")))
end
local function swallowSuper(window)
    local on = window ~= nil and remoteDesktop[window.class] == true
    for _, bind in ipairs(superBinds) do
        bind:set_enabled(on)
    end
end
swallowSuper(hl.get_active_window())
hl.on("window.active", swallowSuper)
