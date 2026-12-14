# 01 — Bootstrap

Goal: take a fresh Omarchy install to the owner's setup with the least risk.

## Prerequisites

- Omarchy 4.6 installed and booted into Hyprland (Lua-based Hyprland config, Quickshell bar).
- Network, a user with `sudo`, and the account that will own the files.
- Dual boot with Windows or Secure Boot: read `docs/10-dual-boot-secure-boot.md` **before** installing, since the
  order (BIOS update, Windows first, Omarchy on its own drive) matters.
- This repo cloned, for example `git clone git@github.com:mirza-ahsan/configs.git ~/configs`.
  (Cloning over SSH needs an SSH key that is registered on GitHub; see "Git and SSH" below.)

Omarchy 4.6 already provides: Hyprland + Quickshell bar and dock, the foot terminal, tmux, Neovim with
LazyVim, Google Chrome (new installs), Folio (files), Omaview (images, video, audio), Omawrite, fzf/ripgrep/fd/
zoxide/starship, mise, node, uv, cmake, docker, bluez, ufw, and the hardware drivers. Do not reinstall or remove
them. **Not** included: ghostty, Brave Origin, clang and OBS (they are in `packages/pacman.txt`), and tmux's plugin
manager (`04`).

## Steps

1. **Review what will change.** `./deploy.sh --dry-run` prints one line per manifest row. `same` means nothing
   to do, `copy`/`append`/`link` are changes, `manual` rows need a human decision.
2. **Packages.** Follow the headers in `packages/pacman.txt` and `packages/aur.txt`. Remove anything the user does
   not want. Things the owner does not use from Omarchy's defaults: Obsidian (remove it) and the native Zoom client
   (Zoom is a web app). Also remove Fantasi, Flowtunes, Pi and the Game Vibes launcher (`08`).
3. **Defaults.** `omarchy install terminal ghostty` and `omarchy default browser brave-origin`.
4. **Deploy.** `./deploy.sh`. Existing files that differ are saved in `~/.configs-backup/<timestamp>/`.
5. **Manual rows**, in this order:
   - Hyprland monitor scale and text size: `docs/02-omarchy-hyprland.md`.
   - tmux `source-file` line: `docs/04-terminal-shell.md`.
   - Mask the hidden browser service: `docs/08-apps-and-defaults.md`.
   - Hotspot widget and Celsius: `docs/07-hotspot-plugin.md`, `docs/02-omarchy-hyprland.md`.
   - Power menu widget on the bar: `docs/09-power-menu-plugin.md`.
   - Git identity (below).
6. **Reload.** `hyprctl reload` (Hyprland), open a new terminal (ghostty/zsh), `tmux source-file ~/.config/tmux/tmux.conf`
   (tmux), restart Neovim (it will install plugins on first start), restart Zed/VS Code.
7. **Editor extensions.** `docs/03-editors.md`.
8. **Optional.** toolchains (`05`), system tweaks (`06`), apps and defaults (`08`), Secure Boot (`10`).

## Git and SSH

Omarchy's `~/.config/git/config` already has good defaults (aliases, `pull.rebase`, `push.autoSetupRemote`,
histogram diffs, rerere). Only add what is missing:

```bash
git config --global user.name  "<name>"
git config --global user.email "<email>"
git lfs install                     # LFS filters (git-lfs is in packages/pacman.txt)
ssh-keygen -t ed25519 -C "<email>"  # only if there is no key yet; never copy a private key into this repo
gh auth login                       # or add ~/.ssh/id_ed25519.pub to GitHub by hand
```

The owner keeps projects under `~/projects/<repo>` (clone with `git@github.com:<user>/<repo>`), with a few
exceptions kept outside it (`~/configs`, `~/aiml`).

## Claude Code

- `claude` on `PATH` is Omarchy's account dispatcher (`~/.local/state/omarchy/agent-accounts/bin/claude`, used by the
  agents panel to switch accounts). It runs the native install in `~/.local/bin/claude`.
- `~/.claude/settings.json` enables the plugins `frontend-design@claude-plugins-official` and
  `clangd-lsp@claude-plugins-official`. Enable them with `/plugin` if missing.
- The owner marked `/` as trusted in `~/.claude.json` (`projects["/"].hasTrustDialogAccepted = true`) so Claude
  Code never asks about folder trust. That removes a safeguard for cloned repositories (their hooks, MCP servers
  and project settings run without a prompt). Only do this if the user asks for it again.

## Verifying

- `./deploy.sh --dry-run` shows only `same` and `manual` rows.
- `nvim --headless "+checkhealth" +qa` (optional), `tmux source-file ~/.config/tmux/tmux.conf`, `hyprctl reload`
  report no errors.
