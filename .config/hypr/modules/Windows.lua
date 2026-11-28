--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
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

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})



hl.window_rule({ match = { class = "kitty" }, border_size = 3})
hl.window_rule({ match = { class = "codium" }, border_size = 3})
hl.window_rule({ match = { class = "discord" }, border_size = 3, opacity = "0.7"})
hl.window_rule({ match = { class = "zen" }, border_size = 3})
hl.window_rule({ match = { class = "steam" }, border_size = 3, opacity = "0.7"})
hl.window_rule({ match = { class = "thunar" }, border_size = 3})
hl.window_rule({ match = { class = "xarchiver" }, border_size = 3, opacity = "0.7", float = true, move = {"cursor_x", "cursor_y"}})
hl.window_rule({ match = { title = "Rename.*" }, float = true, move = {"cursor_x", "cursor_y"}})
hl.window_rule({ match = { class = "xed" }, border_size = 3 })

