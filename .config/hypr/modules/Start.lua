-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
 hl.on("hyprland.start", function ()
    hl.exec_cmd("sleep 1 && pkill -x skwd-walld")
    hl.exec_cmd("sleep 2 && systemctl --user enable --now skwd-walld.service")
    hl.exec_cmd("systemctl --user enable --now hyprpolkitagent.service")
    hl.exec_cmd("systemctl --user enable --now NetworkManager.service")
    hl.exec_cmd("sleep 3 && hyprpm reload")
    hl.exec_cmd("quickshell")
    hl.exec_cmd("elephant && walker --gapplication-service")
    hl.exec_cmd("sleep 1 && openrgb --startminimized")
 end)

