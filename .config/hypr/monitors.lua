-- https://wiki.hypr.land/configuring/core/monitors/

-- defaults
hl.monitor({ output = "", mode = "highres", position = "auto", scale = 1 })

-- laptop
-- hl.monitor({ output = "eDP-1", mode = "highres", position = "auto", scale = 1.2 })

-- home
hl.monitor({ output = "desc:Dell Inc. DELL P3223QE 5KJ4G34", mode = "highres", position = "auto", scale = 1.5 })

-- maru
---- tv
hl.monitor({
    output = "desc:Philips Consumer Electronics Company Philips UHDTV 0x01010101",
    mode = "1920x1080@120.00Hz",
    position = "auto",
    scale = 1,
})

-- work
---- left
hl.monitor({ output = "desc:Dell Inc. DELL P2423 JWL7VJ3", mode = "highres", position = "-3840x0", scale = 1 })
---- middle
hl.monitor({ output = "desc:Dell Inc. DELL P2423 C1WRVJ3", mode = "highres", position = "-1920x0", scale = 1 })

-- rehearsal room
hl.monitor({
    output = "desc:Dell Inc. DELL U2412M Y1H5T1CO3W6L",
    mode = "highres",
    position = "auto",
    scale = 1,
    mirror = "eDP-1",
})

-- unscale XWayland
hl.config({ xwayland = { force_zero_scaling = true } })
