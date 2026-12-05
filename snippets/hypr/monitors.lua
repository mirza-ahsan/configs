-- MACHINE-SPECIFIC, not deployed automatically (manifest mode: manual).
-- Since Omarchy 4.6 the monitor panel in the top bar (or `omarchy hyprland monitor scaling <n>`) sets scale,
-- resolution and arrangement per monitor, and its saved choice wins over this file. These lines are the
-- reference fallback from a 14" 3840x2400 panel (scale 2), for ~/.config/hypr/monitors.lua.
-- See docs/02-omarchy-hyprland.md, "Scaling and font size".
local omarchy_monitor_scale = 2
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })
