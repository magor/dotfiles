-- https://wiki.hypr.land/configuring/core/autostart/

hl.on("hyprland.start", function()
    -- import env first, then bring up graphical-session.target (kanshi, udiskie, syncthingtray);
    -- chained so units with ConditionEnvironment=WAYLAND_DISPLAY see it
    hl.exec_cmd("dbus-update-activation-environment --systemd HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY XDG_CURRENT_DESKTOP && systemctl --user start hyprland-session.target")
    hl.exec_cmd("noctalia")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent") -- https://wiki.hypr.land/Hypr-Ecosystem/hyprpolkitagent/#usage
end)

hl.on("hyprland.shutdown", function()
    hl.exec_cmd("systemctl --user stop graphical-session.target")
end)
