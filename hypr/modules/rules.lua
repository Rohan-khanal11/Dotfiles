local p = require("modules.programs")

-- ============================================================
--  Window rules
-- ============================================================

-- Browser always opens on workspace 2
hl.window_rule({
    name      = "brave-workspace",
    match     = { class = p.browser },
    workspace = 2,
})

-- Ignore apps asking to maximize themselves
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

--Floatin Calc
hl.window_rule({
    name  = "calculator-float",
    match = { class = "^(org.gnome.Calculator)$" },

    float  = true,
    size   = { 360, 520 },
    move  = { "monitor_w - window_w - 20", "monitor_h - window_h - 20" },
})

-- Fix XWayland drag-and-drop ghost windows stealing focus
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})
