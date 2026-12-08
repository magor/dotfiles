hl.config({
    general = {
        -- layout = "dwindle",
        layout = "master",
    },
    -- https://wiki.hypr.land/configuring/layouts/dwindle-layout/
    dwindle = {
        preserve_split = true, -- you probably want this
    },
    -- https://wiki.hypr.land/configuring/layouts/master-layout/
    master = {
        new_status = "master",
        -- orientation = "center",
        -- mfact = 0.65,
    },
})
