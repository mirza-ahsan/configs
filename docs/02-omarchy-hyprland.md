# 02 — Omarchy and Hyprland

Omarchy 4 configures Hyprland in **Lua**. `~/.config/hypr/hyprland.lua` loads Omarchy's defaults, then your own
`monitors.lua`, `input.lua`, `bindings.lua`, `looknfeel.lua`, `autostart.lua`, then Omarchy's toggles. Package updates improve the
defaults without touching these files, so keep personal changes in them and nowhere else.

This repo adds its changes as **marked blocks appended** to those files (`snippets/hypr/`, applied by
`deploy.sh`). Re-running replaces the block instead of duplicating it. Block markers look like
`-- >>> configs: snippets/hypr/bindings.lua`.

## Keybinds (snippets/hypr/bindings.lua)

Omarchy defaults stay, except for the keys below. List all bindings with `omarchy menu keybindings --print`.

| Key | Action | Replaces |
|---|---|---|
| `SUPER+Q` | Close window (Omarchy default since 4.5; no personal bind) | `SUPER+W` (unbound, freed for WhatsApp) |
| `SUPER+B` | Brave Origin | |
| `SUPER+Z` | Zed | |
| `SUPER+E` | File manager (Folio; Omarchy's own key for it is `SUPER+SHIFT+F`) | |
| `SUPER+W` | WhatsApp web app | Close window |
| `SUPER+G` | GitHub in a Brave Origin tab (not a web app) | Toggle window grouping |
| `SUPER+Y` | YouTube web app | |
| `SUPER+C` | VS Code | Universal copy |
| `SUPER+V` | Clipboard manager | Universal paste (clipboard manager was `SUPER+CTRL+V`) |
| `SUPER+X` | System menu | Universal cut |
| `SUPER+SHIFT+S` | Screenshot | Google Maps web app |
| `SUPER+SHIFT+X`, `SUPER+SHIFT+ALT+X` | unbound | Omarchy's X and X Post web apps |
| `F9` | Toggle the built-in touchpad (local script, see below; not in the snippet) | |

Pattern: `hl.unbind("<chord>")` first, then `o.bind("<chord>", "<description>", <action>)`. Actions are a
shell command string, `{ launch = "cmd" }`, `{ omarchy = "name" }`, `{ webapp = "url", focus = true }`, or an
`hl.dsp.*` dispatcher.

### F9 touchpad toggle (MACHINE-SPECIFIC)

The reference laptop binds `F9` in its live `bindings.lua` with
`o.bind("F9", "Toggle touchpad", "touchpad-toggle")`. `~/.local/bin/touchpad-toggle` contains the touchpad's device
name (get yours from `hyprctl devices`):

```bash
#!/usr/bin/env bash
# Toggle the built-in touchpad on/off. State lives in $XDG_RUNTIME_DIR.
dev="<touchpad-device-name>"
flag="${XDG_RUNTIME_DIR:-/tmp}/touchpad-disabled"
if [[ -e $flag ]]; then
  hyprctl eval "hl.device({ name = \"$dev\", enabled = true })" >/dev/null && rm -f "$flag" && notify-send -t 1500 "Touchpad enabled"
else
  hyprctl eval "hl.device({ name = \"$dev\", enabled = false })" >/dev/null && : >"$flag" && notify-send -t 1500 "Touchpad disabled"
fi
```

## What changed in Omarchy 4.6 (checked on 4.6.0-1, upgraded from 4.5 on 2026-12-05)

The personal Hyprland files kept working. The upgrade itself needs care: see `06`, "Updates".

- Apps: **Folio** replaces Nautilus, **Omaview** replaces imv and mpv-mpris, Omawrite opens Markdown. New installs
  use Google Chrome and foot; an upgrade keeps your browser and terminal. The old `{ omarchy = "nautilus" }` binding
  action still works but the current name is `files`.
- The default browser is kept running hidden after its windows close; the owner turns that off (`08`).
- Boot and login: Omarchy's own boot splash replaces Plymouth, and greetd replaces SDDM (`06`).
- Screensaver: a native one that covers every display, bar included, and closes on mouse or key input. The 4.5
  workaround service this repo carried is gone.
- Touchpad gestures are on by default: three fingers left/right switch workspace, up opens the Quake console, down the
  menu; four fingers left/right move the window, down toggles fullscreen. Turn off with
  `omarchy_default_gestures = false` in `hyprland.lua`.
- Monitors: scale, resolution and arrangement are set in the rebuilt display panel and saved per monitor.
- Dock: `omarchy dock visibility always|first-app|hidden|off` (the owner's upgraded laptop has `hidden`).
- Keys: `SUPER+CTRL+X` agents panel, `SUPER+SHIFT+CTRL+A` default agent, `SUPER+M` minimize to the dock,
  `SUPER+backtick` Quake console, `SUPER+S` scratchpad.
- Also new: local AI models in the agents panel, and `omarchy boot switch` to move from Limine to systemd-boot (`06`).

Still true from 4.5: `SUPER+Q` closes windows by default (a second personal bind would close two); `SUPER+L` cycles
tiling, scrolling and floating per workspace (`SUPER+ALT+L` backwards); workspaces are per monitor; Calculator
`SUPER+SHIFT+Q`, Activity `SUPER+SHIFT+T`, Network `SUPER+CTRL+N`; screenshots go to the clipboard by default; the
update channel lives under Update > Channel. A theme intro in `backgrounds/intros/<wallpaper-name>.mp4` plays once;
a looping video wallpaper is a video file in `~/.config/omarchy/backgrounds/<theme>/` (looping 4K costs CPU).

## Layout

`looknfeel.lua`: `general.layout = "scrolling"` (niri-style horizontal scrolling columns) as the default.
`SUPER+L` toggles it per workspace. Window resizing keys are Omarchy's defaults:
`omarchy menu keybindings --print | grep -i resize`.

## Input (snippets/hypr/input.lua)

- Touchpad: natural scrolling, adaptive acceleration. MACHINE-SPECIFIC device name, get it from `hyprctl devices`.
- Mouse: `accel_profile = "flat"`, `sensitivity = 0` (1:1 movement).
- Keyboard: `kb_options = ""` — Caps Lock stays Caps Lock and Right Alt stays a normal Alt (no Compose key). The layout
  itself stays Omarchy's (from `/etc/vconsole.conf`).

## Window rules (snippets/hypr/hyprland.lua)

- Papers (PDF/EPUB viewer) floats like Evince does by default.
- Brave Origin is treated like the other Chromium browsers (Omarchy's rule only matches `brave-browser`),
  so it gets the same slight transparency instead of the default app opacity.
- VLC gets `idle_inhibit = "focus"`: it runs through XWayland and cannot ask Wayland to block idle, so Omarchy's
  screensaver (150 s) started mid-playback. mpv is native Wayland and inhibits by itself. The rule only applies to
  windows opened after it is loaded.
- Steam games get `idle_inhibit = "fullscreen"` (class `^steam_app_.*$`; Hyprland matches the whole class, so a bare
  prefix like `^steam_app_` never matches `steam_app_1091500`). Proton games run through XWayland and
  cannot block idle, and controller input (DualSense through Steam Input) never resets Hyprland's idle timer, so
  the screensaver started 150 s into Cyberpunk. Omarchy's own rule matches only the Steam client (class `steam`).
  Only while fullscreen, so a windowed game in the background does not keep the screen awake. Restart a running
  game after loading the rule. The reference laptop has no Steam, so this rule is not applied there.

## Scaling and font size (MACHINE-SPECIFIC)

Reference machine: 14" 16:10 panel, 3840x2400, about 286 DPI.

| Scale | Effective size | Verdict |
|---|---|---|
| 3x | 1280x800 | too big |
| **2x** | **1920x1200** | **chosen**: crisp, same density as a 15.6" 1080p laptop |
| 1.6x | 2400x1500 | more room, small text, fractional scaling can blur some apps |

How to set it (the display panel in the top bar does the same):

```bash
omarchy hyprland monitor scaling 2     # this monitor's scale; the saved choice wins over monitors.lua
omarchy display text size 16           # shell, GTK and terminal text; whole numbers 9-20, owner uses 16
```

`snippets/hypr/monitors.lua` holds the fallback for monitors without a saved choice. `omarchy display text size` writes `[font] base-size` in `~/.config/omarchy/shell.toml` and adjusts GTK and the
terminal. For other displays: aim for an effective resolution near 1920x1200 and pick the text size by eye.
Ghostty's `font-size` lives in `home/.config/ghostty/config`; if text looks wrong, make sure it agrees with the
text-size command.

## Omarchy shell

- Bar layout: `~/.config/omarchy/shell.json` (`bar.layout.left/center/right`, a list of `{ "id": ... }`).
  Only the hotspot widget is added by this repo (see `07`). `omarchy bar --help` lists commands for moving widgets.
- Celsius: the widgets follow the system locale (`en_US` means Fahrenheit), so set it per widget in `shell.json`:
  `{ "id": "omarchy.weather", "unit": "metric" }` and `{ "id": "omarchy.elsewhen", "units": "C", "cities": [...] }`
  (the key is `unit` on the weather widget and `units` on the World Clock). Clicking a temperature in the World
  Clock panel also flips it.
- Weather on StormFiber: under 4.5, Open-Meteo answered `403` to curl's default User-Agent and the widget stayed
  hidden. 4.6 sends its own User-Agent, so no workaround is needed.
- Themes: never edit colors here. `omarchy theme set <name>` changes everything, including Zed (`omazed`
  hook in `~/.config/omarchy/hooks/theme-set.d/omazed`, plus `omazed-boost` for syntax colors, docs/03), VS Code and Neovim (hot reload).
- Menu: `~/.config/omarchy/extensions/omarchy-menu.jsonc` hides Install menu entries the owner does not use (whole
  Service, AI, Gaming and Windows sections, plus unwanted browsers, editors, terminals and language setups). Nothing is
  deleted; remove a line to bring an entry back.
- Night light: `~/.config/hypr/hyprsunset.conf` is Omarchy's default.
- Boot menu look: `docs/06-system-tweaks.md`.
