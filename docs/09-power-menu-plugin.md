# 09 — Power menu bar widget (`hornet.power-menu`)

An Omarchy shell plugin (Quickshell QML) that puts a power button at the far right of the top bar, like the
session menu in Dank Material Shell or the Apple menu on macOS. Clicking it opens a small popup under the icon
with Lock, Sleep, Log out, Restart, Restart to BIOS and Shut down (and Hibernate where it is set up). It follows
the Omarchy theme, language and text size because it is built from Omarchy's own `qs.Ui` components
(`BarIconButton`, `KeyboardPanel`, `PanelKeyCatcher`, `CursorSurface`, `PanelSeparator`).

Files (`omarchy-plugins/hornet.power-menu/`):

| File | Role |
|---|---|
| `manifest.json` | Plugin id, a `bar-widget` kind, default section `right` |
| `Panel.qml` | Bar button, the popup, the actions and an IPC target `hornet.power-menu` |
| `i18n/en.json` | The row labels and confirmation texts |
| `tests/run-tests.sh` | 41 checks against the widget on the live bar, all in dry run (nothing is really run) |

## What each row runs

Omarchy's own commands, so apps are closed cleanly before the session ends. Sleep and Hibernate use the same
commands as Omarchy's System menu (SUPER+ESCAPE), from `default/omarchy/omarchy-menu.jsonc`.

| Row | Command | Shown when | Asks first |
|---|---|---|---|
| Lock | `omarchy-system-lock` | always | no |
| Sleep | `systemctl suspend` | `! omarchy-toggle-enabled suspend-off && ! omarchy-sleep-disabled` | no |
| Hibernate | `systemctl hibernate` | `omarchy-hibernation-available && ! omarchy-sleep-disabled` | no |
| Log out | `omarchy system logout` | always | yes |
| Restart | `omarchy system reboot` | always | yes |
| Restart to BIOS | `omarchy system firmware` | UEFI (`/sys/firmware/efi` exists) | yes |
| Shut down | `omarchy system shutdown` | always | yes |

"Asks first" means the first click (or Enter) turns the row red with "Click again to ...", and only a second one
runs it. Moving to another row, Escape, or 4 seconds without a second click cancels it. The owner's laptop has
no hibernation set up, so Hibernate is normally hidden.

Keyboard: the first arrow or `j`/`k` press shows the cursor, then arrows or `j`/`k` move, Enter runs, Escape
closes (or cancels a pending confirmation first). Clicking outside the popup closes it.

## Install

1. `./deploy.sh` copies the folder to `~/.config/omarchy/plugins/hornet.power-menu`.
2. `omarchy plugin validate ~/.config/omarchy/plugins/hornet.power-menu`, then
   `omarchy plugin enable hornet.power-menu --after omarchy.power`. It must be the **last** item in
   `bar.layout.right` in `~/.config/omarchy/shell.json`, after the battery widget (`omarchy.power`); move its
   `{ "id": "hornet.power-menu" }` entry there by hand if something else ends up after it.
3. Look at it without touching the bar: `omarchy agent look plugin ~/.config/omarchy/plugins/hornet.power-menu`.

## Testing and dry run

- `omarchy-plugins/hornet.power-menu/tests/run-tests.sh` needs the widget on the bar and `wtype`. It turns dry
  run on over IPC, checks every row's command, the keys, the confirmation, and runs every row, then turns dry run
  off. It aborts if dry run is ever off before it presses Enter. 41 of 41 passed on Omarchy 4.6.0.
- Dry run shows the command in a notification instead of running it. Turn it on with
  `omarchy-shell hornet.power-menu setDryRun true` (lost when the plugin reloads) or `"dryRun": true` on the
  widget's `shell.json` entry. `omarchy-shell hornet.power-menu state` prints the rows, their commands, the
  cursor and the last command as JSON.

## Behavior to know

- Saving a plugin file makes the shell log `Local plugin changed` and rebuild the widget, but on Omarchy 4.6.0 it
  kept running the previously loaded code. Run `omarchy-restart-shell` after editing the QML, and check the
  change took (for example with the `state` IPC call).
- The rows are a fixed list of commands; nothing from outside is passed to a shell.
