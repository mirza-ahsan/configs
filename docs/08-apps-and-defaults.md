# 08 — Apps, web apps and defaults

## Applications

Packages are listed in `packages/`. Roles on the original machine:

| Role | App |
|---|---|
| Browser | Brave Origin (default), `SUPER+B`; Zen installed as a second browser |
| Editors | Zed (`SUPER+Z`), VS Code (`SUPER+C`), Neovim (Omarchy's default editor) |
| Terminal | Ghostty + tmux |
| Files | Folio (Omarchy), `SUPER+E` |
| PDF | **PdfCraft** (AUR `pdfcraft-bin`) as the default for PDF; Papers for comic-book and DjVu files |
| EPUB | Foliate |
| Markdown | Omawrite (Omarchy) |
| Images, audio | Omaview (Omarchy) |
| Video | VLC for every video type |
| Chat | Discord through Vesktop (the `discord://` handler), WhatsApp as a web app |
| Music | Spotify |
| Agents | Claude Code (default agent), Codex, Pi |
| Zoom | **web app only**, never the native client |
| Obsidian | removed |

## Closing the browser really closes it

Omarchy 4.6 starts the default (Chromium-based) browser with no window and keeps it running after the last window
closes, so it opens instantly (user service `omarchy-browser-prewarm`, about 380 MB by Omarchy's estimate). The owner
wants closed apps to be closed, so it is masked, which is the way the unit file says to turn it off:

```bash
systemctl --user stop omarchy-browser-prewarm.service
systemctl --user mask omarchy-browser-prewarm.service
```

The browser then takes a fraction of a second longer to open. Undo with
`systemctl --user unmask omarchy-browser-prewarm.service && systemctl --user start omarchy-browser-prewarm.service`.

## Web apps

`packages/webapps.tsv` lists the web apps. Create each one with Omarchy's tool so Omarchy manages the launcher
and icon: `omarchy webapp install "<name>" "<url>" "<icon-url>"` (Zoom already ships with Omarchy).
WhatsApp and YouTube also have `SUPER` bindings through `snippets/hypr/bindings.lua` (GitHub opens as an ordinary browser tab).

## Default applications

```bash
omarchy default browser brave-origin                                # browser, including XDG http/https handlers
omarchy install terminal ghostty                                    # terminal
xdg-mime default vesktop.desktop x-scheme-handler/discord
xdg-mime default ai.storyteller.pdfcraft.desktop application/pdf    # only after PdfCraft is installed
# VLC for every video type that Omaview or VLC declares (Omarchy 4.6 gives many of them to Omaview)
grep -h '^MimeType=' /usr/share/applications/{omaview,vlc}.desktop | cut -d= -f2- | tr ';' '\n' \
  | grep '^video/' | sort -u | xargs xdg-mime default vlc.desktop
```

Pictures and audio stay with Omaview. Check with `xdg-mime query default <mime>`; edit through `xdg-mime` or `omarchy default`, not by hand. If PdfCraft
does not open files passed to it, check that the `Exec=` line of its `.desktop` file ends with a file placeholder
(`%f`, `%u` or `%U`).

## Claude desktop

`home/.config/claude-desktop-flags.conf` holds `--password-store=gnome-libsecret`; `/usr/bin/claude-desktop` reads
that file on every launch. Electron only detects a keyring on GNOME, KDE and similar desktops, so on Hyprland it
fell back to no keyring and showed a yellow "No system keyring" warning at the bottom right. The flag points it at
the GNOME Keyring that Omarchy already runs (Secret Service). Restart the app after deploying; sign in again if it
asks.

## Claude Code

See `docs/01-bootstrap.md` ("Claude Code"). Settings in `~/.claude/` and `~/.claude.json` are deliberately not
mirrored here because they hold tokens and per-machine state.
