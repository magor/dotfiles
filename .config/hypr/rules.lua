-- https://wiki.hypr.land/configuring/core/rules/window-rules/

local function dialog(match)
    hl.window_rule({
        match = match,
        float = true,
        center = true,
        size = { "monitor_w * 0.7", "monitor_h * 0.7" },
    })
end

-- File choosers / save dialogs (Firefox portal, GTK)
dialog({ class = [[^(org\.freedesktop\.impl\.portal\.desktop\.gtk)$]] })
dialog({ class = "^([Xx]dg-desktop-portal-gtk)$" })
-- Bitwig uses GTK3 file dialogs via XWayland (oversized under GDK_SCALE + fractional scale)
dialog({ class = "^(Show-file-dialog-gtk3)$" })
-- Native dialog titles (fallback)
dialog({ title = "^(Save|Open|Save As|Save Project|Select Project|Download|Export)" })

-- Stop Firefox/portal from requesting maximize (classic “comically large” picker)
hl.window_rule({
    match = { class = [[^(firefox|org\.freedesktop\.impl\.portal\.desktop\.gtk|[Xx]dg-desktop-portal-gtk|Show-file-dialog-gtk3)]] },
    suppress_event = "maximize",
})

-- syncthing
hl.window_rule({ match = { title = [[^Syncthing Tray( \(.*\))?$]] }, float = true })

-- smart gaps
-- workaround for removed option `no_gaps_when_only = 1`
-- https://wiki.hypr.land/configuring/core/rules/workspace-rules/
for _, ws in ipairs({ "w[t1]", "w[tg1]", "f[1]" }) do
    hl.workspace_rule({ workspace = ws, gaps_out = 0, gaps_in = 0 })
    hl.window_rule({ match = { float = false, workspace = ws }, border_size = 0, rounding = 0 })
end

-- teamviewer: a session window on a hidden workspace gets no frame callbacks, its
-- Qt render thread blocks on swap and stalls the shared GUI thread, so the visible
-- session crawls. Keep hidden windows ticking (at misc.render_unfocused_fps).
hl.window_rule({ match = { class = "^(TeamViewer)$" }, render_unfocused = true })

-- qjackctl - main window floating
hl.window_rule({ match = { class = "QjackCtl", initial_title = [[^\(.*]] }, float = true })

-- https://github.com/hyprwm/Hyprland/issues/6543#issuecomment-2399352274
hl.window_rule({
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
