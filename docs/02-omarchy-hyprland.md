# 02 — Omarchy and Hyprland

Omarchy 4 configures Hyprland in **Lua**. `~/.config/hypr/hyprland.lua` loads Omarchy's defaults, then your own
`monitors.lua`, `input.lua`, `bindings.lua`, `looknfeel.lua`, `autostart.lua`. Package updates improve the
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
| `SUPER+E` | File manager (nautilus) | |
| `SUPER+W` | WhatsApp web app | Close window |
| `SUPER+G` | GitHub in a Brave Origin tab (not a web app) | Toggle window grouping |
| `SUPER+Y` | YouTube web app | |
| `SUPER+C` | VS Code | Universal copy |
| `SUPER+V` | Clipboard manager | Universal paste (clipboard manager was `SUPER+CTRL+V`) |
| `SUPER+X` | System menu | Universal cut |
| `SUPER+SHIFT+S` | Screenshot | Google Maps web app |
| `SUPER+SHIFT+X`, `SUPER+SHIFT+ALT+X` | unbound | Omarchy's X and X Post web apps |

Pattern: `hl.unbind("<chord>")` first, then `o.bind("<chord>", "<description>", <action>)`. Actions are a
shell command string, `{ launch = "cmd" }`, `{ omarchy = "name" }`, `{ webapp = "url", focus = true }`, or an
`hl.dsp.*` dispatcher.

## What changed in Omarchy 4.5 (checked on 4.5.0-3)

Update from 4.0.x: the personal files above kept working; nothing needed rewriting except the duplicate
`SUPER+Q` bind (4.5 binds Close window itself, so a second bind closes two windows).

- Layout: `SUPER+L` cycles tiling, scrolling and floating per workspace (`SUPER+ALT+L` backwards); floating
  workspaces get a dock. Workspaces are per monitor, so `SUPER+<number>` only switches the focused monitor.
- Moved defaults: Calculator `SUPER+SHIFT+Q`, Activity `SUPER+SHIFT+T`, Network `SUPER+CTRL+N`; Nightlight has no
  key (Trigger > Toggle). Drop-down console on `SUPER+backtick` or `SUPER+S`. Holding Right Alt or F9 is
  push-to-talk dictation. `SUPER+I` toggles the input method.
- Screenshots go to the clipboard by default (Omasnap); the personal `SUPER+SHIFT+S` bind still wins.
- Update channel (Stable, RC, Edge, Dev) lives under Update > Channel.
- Theme intros: a theme can ship a short clip in `backgrounds/intros/<wallpaper-name>.mp4`. It plays **once** at
  login and when the theme or wallpaper changes, then the still wallpaper stays. That is by design, not a bug.
  A looping video wallpaper is a video file placed in `~/.config/omarchy/backgrounds/<theme>/` (mp4, m4v, mov,
  webm, mkv, avi); looping 4K costs noticeable CPU on weak machines.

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
  game after loading the rule.

## Scaling and font size (MACHINE-SPECIFIC)

Reference machine: 14" 16:10 panel, 3840x2400, about 286 DPI.

| Scale | Effective size | Verdict |
|---|---|---|
| 3x | 1280x800 | too big |
| **2x** | **1920x1200** | **chosen**: crisp, same density as a 15.6" 1080p laptop |
| 1.6x | 2400x1500 | more room, small text, fractional scaling can blur some apps |

How to set it (do not hand-edit unless these tools are missing):

```bash
omarchy-hyprland-monitor-scaling 2     # writes the two locals at the top of ~/.config/hypr/monitors.lua
omarchy-display-text-size 16           # shell, GTK and terminal text; whole numbers 9-20, owner uses 16
```

`omarchy-display-text-size` writes `[font] base-size` in `~/.config/omarchy/shell.toml` and adjusts GTK and the
terminal. For other displays: aim for an effective resolution near 1920x1200 and pick the text size by eye.
Ghostty's `font-size` lives in `home/.config/ghostty/config`; if text looks wrong, make sure it agrees with the
text-size command.

## Omarchy shell

- Bar layout: `~/.config/omarchy/shell.json` (`bar.layout.left/center/right`, a list of `{ "id": ... }`).
  Only the hotspot widget is added by this repo (see `07`).
- Celsius: the widgets follow the system locale (`en_US` means Fahrenheit), so set it per widget in `shell.json`:
  `{ "id": "omarchy.weather", "unit": "metric" }` and `{ "id": "omarchy.elsewhen", "units": "C", "cities": [...] }`
  (the key is `unit` on the weather widget and `units` on the World Clock). Clicking a temperature in the World
  Clock panel also flips it.
- The weather widget hides itself until it has data. On StormFiber, Open-Meteo answers `403` to curl's default
  User-Agent for the widget's long request, so it stayed hidden (checked 2026-12-02; the World Clock's shorter
  request works). A `user-agent = ...` line in `~/.curlrc` gets past it but applies to all curl use, so it was
  not added.
- Themes: never edit colors here. `omarchy theme set <name>` changes everything, including Zed (`omazed`
  hook in `~/.config/omarchy/hooks/theme-set.d/omazed`), VS Code and Neovim (hot reload).
- Extra menu entries: `~/.config/omarchy/extensions/omarchy-menu.jsonc` (unused by the owner).
- Night light: `~/.config/hypr/hyprsunset.conf` is Omarchy's default.
- Boot menu look: `docs/06-system-tweaks.md`.

## Screensaver guard (workaround for an Omarchy 4.5 race)

Sometimes the screensaver opened tiled just below the top bar (not floating/fullscreen, scrollable, effect sized for the
wrong window). The effect (`ttfx`) measures the terminal once at start and Omarchy's script only waits out the 80x24
default size. `~/.local/bin/omarchy-screensaver-guard` (user service `omarchy-screensaver-guard`) watches Hyprland's
event socket for `org.omarchy.screensaver` windows, forces float + fullscreen whenever they are not, and restarts the
effect once the size has stopped changing so it is measured against the final size. Reproduced by turning off float and
fullscreen on the window with `hl.dsp.window.float/fullscreen` dispatches; the guard repaired it in under 2 s.
The guard also hides the bar while a screensaver is open. Omarchy 4.5 opens the screensaver on a special workspace
(`special:screensaver-<monitor>`), and the bar only fades for a fullscreen window on the *regular* active workspace,
so it stayed drawn over a correctly fullscreen screensaver. The guard runs `omarchy-toggle-bar on` when a screensaver
opens and `off` when the last one closes, skips it if the bar was already hidden by the user, and keeps a marker in
`$XDG_RUNTIME_DIR` so a restarted guard still brings the bar back.
Remove when Omarchy fixes it: `systemctl --user disable --now omarchy-screensaver-guard`, then delete the script, the
unit, and the two manifest rows.
