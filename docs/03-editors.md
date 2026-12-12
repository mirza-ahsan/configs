# 03 — Editors: Neovim, Zed, VS Code (and Codeforces)

One principle across all three: **one language server and one formatter per language, no duplicate
diagnostics**, and **no theme settings** (Omarchy drives colors for every editor).

## Language tooling matrix

| Language | LSP | Formatter on save | Notes |
|---|---|---|---|
| Python | pyrefly (types) + ruff (lint) | ruff format (Neovim, Zed); Black (VS Code) | see "Python without duplicate warnings" |
| C / C++ | clangd | clang-format (style from `~/.clang-format`) | clang is the default compiler everywhere |
| Go | gopls | gofmt | |
| Rust | rust-analyzer | rustfmt (LSP) | Neovim only |
| TypeScript / JavaScript | ts_ls (Neovim), built in (Zed) | prettier | |
| Lua | lua_ls | stylua | Neovim only |
| Shell | | shfmt | Neovim only |

System binaries are used wherever possible (`mason = false` in the Neovim config) so Mason copies never shadow
the packages. Mason only holds prettier, shfmt, stylua, ts_ls and lua_ls.

## Neovim (`home/.config/nvim`, on top of Omarchy's LazyVim)

Omarchy ships LazyVim with its theme hot-reload plugin; this repo only adds files next to it. Files that are
**not** here on purpose (Omarchy owns them): `lua/plugins/theme.lua`, `all-themes.lua`,
`omarchy-theme-hotreload.lua`, `lualine-transparent.lua`, `plugin/after/transparency.lua`, `example.lua`,
`lazy-lock.json`.

What the personal files do:

- `options.lua`: Zed-like feel — block cursor, `scrolloff = 8`, 4-space indent, relative numbers, no swap,
  persistent undo, format on save (`vim.g.autoformat = true`). Loads `config/remote_clipboard.lua` first.
- `keymaps.lua`: Space is leader and localleader; `<leader>y` yank to clipboard; `<leader>pv` netrw;
  `<C-S-e>` netrw side panel (Zed's ctrl-shift-e); `J/K` move blocks in visual mode; centered scrolling and
  search; `go` = start of document; `<leader>sv/sh/se/sx` splits; `Ctrl-h/j/k/l` window navigation; snacks
  pickers (`<leader>pf` files, `<leader>fg` grep, `<leader>fb` buffers, `<leader>fh` help); `gl` shows the
  full diagnostic, `[d`/`]d` jump, `<leader>f` formats, `--` code action; `<leader>r` compiles and runs a C
  file with clang or an assembly file in DOSBox, `<leader>d` runs assembly under the AFD debugger (needs
  `nasm`, `dosbox`; see `05`).
- `autocmds.lua`: trims trailing whitespace on save, absolute line numbers in insert mode, no comment
  continuation on new lines, **semantic tokens off** (Treesitter colors win).
- `plugins/personal.lua`: LSP servers and keys, conform formatters, blink.cmp (`super-tab` keymap),
  noice/gitsigns/snacks tweaks, neo-tree and bufferline disabled (netrw instead), Treesitter parsers,
  image.nvim + molten-nvim for Jupyter-style work.
- `snacks-animated-scrolling-off.lua`, `disable-news-alert.lua`: quiet UI.

### Python without duplicate warnings

pyrefly (type checker) and ruff (linter) both report unused imports, undefined names and unused variables,
which showed every problem twice. The fix lives in `personal.lua`:

```lua
ruff = { mason = false, init_options = { settings = { lint = { ignore = { "F401", "F821", "F841" } } } } }
```

pyrefly keeps those three; every other ruff rule (E, W, I, B, project-specific ones) still reports once, and
project `ruff.toml` / `pyproject.toml` settings still apply. pyrefly runs with `typeCheckingMode = "default"`:
the old `"basic"` preset misses plain type errors (wrong return/argument types). `"strict"` adds hundreds of
"missing annotation" errors on ML/notebook code, so it is not used. Same setting is in Zed. Check with a
file containing an unused import, an undefined name and `def f(x: int) -> str: return x`.

### Other deliberate choices

- Inlay hints are **off** (`inlay_hints = { enabled = false }`): no `format:` argument labels inline.
  `<leader>uh` toggles them per buffer.
- flash.nvim's `S` mapping is disabled so Shift-S keeps its built-in meaning (clear the line, keep the
  indent). flash's `s` jump still works.
- LazyVim's `<C-s>` (save) exists but tmux's prefix is Ctrl+S, so use `:w` inside tmux.
- Testing headless: `doautocmd User VeryLazy` first, or keymaps are not defined yet.

## Zed (`home/.config/zed`)

- `settings.json`: Vim mode, relative line numbers, JetBrainsMono Nerd Font 20, AI disabled, file tabs shown, otherwise
  quiet chrome (minimap off, buttons hidden), `session.trust_all_worktrees`, format on save, per-language servers as
  in the matrix above, pyrefly settings (default preset), auto-install of `charmed-icons`, `pyrefly`, `ruff`.
  The `theme` key is absent: the `omazed` package sets it to `Omazed` on its first run. If an older theme name is
  still there, set `"theme": "Omazed"` by hand.
- Syntax colors: omazed builds `~/.config/zed/themes/omazed.json` from the Omarchy theme. With an almost all-grey theme
  (Solitude, Matte Black, Vantablack, White) every token came out grey and highlighting looked absent. The theme-set
  hook `~/.config/omarchy/hooks/theme-set.d/omazed` therefore runs `omazed-boost` after omazed. For grey themes it
  gives code tokens soft, low-saturation colors at even brightness: steel blue keywords, sage functions, sand strings,
  terracotta numbers and constants, lavender types. Variables, operators and comments keep the theme's greys. Themes
  that already have colors keep them. Keywords are bold and comments italic in every theme. Edit `ROLES` in the
  script to change a color, then rerun the hook: `~/.config/omarchy/hooks/theme-set.d/omazed "$(cat
  ~/.local/state/omarchy/current/theme.name)"`.
- `keymap.json`: ctrl-shift-e toggles the right project dock, `g o` start of document, space-leader file finder,
  splits, format, rename, diagnostics, `- -` code actions, `K` hover.
- Extensions install themselves from `auto_install_extensions`; list in `packages/zed-extensions.txt`.

## Codeforces (`home/.local/bin/cf`, `home/codeforces`)

Python only. Click the Competitive Companion button on a problem page and an **empty** solution file opens in Zed
with the samples saved. There is deliberately no template or boilerplate: all code is written by hand. Everything
else is a terminal command (Zed's terminal panel or any other); there are no Zed keys or tasks. A machine set up
before 2026-12-07 still has them: delete `~/codeforces/.zed` (the keys go with the next copy of `keymap.json`).

| Command | What it does |
|---|---|
| `cf test` | run every saved test; whitespace ignored, floats to 1e-6 |
| `cf submit` | test, copy the code, open the submit page, notify the verdict |
| `cf add` | add a test of your own |
| `cf pick 1200 dp` | open a random unsolved problem at a rating, optionally by tag |
| `cf handle <name>` | once; enables verdict popups and skips solved problems |

The Python builds are the ones in the Codeforces language list: **PyPy 3.10 (7.3.15)**, the default for tests and
the one to submit with, and **Python 3.13.2** (`cf test --cpython`). The distribution's
`pypy3` is newer and `uv` only offers a later PyPy 3.10, so PyPy comes from its official tarball. Neither needs root.

Set up after `deploy.sh`:

```bash
f=pypy3.10-v7.3.15-linux64.tar.bz2
tmp=$(mktemp -d) && curl -L -o "$tmp/$f" "https://downloads.python.org/pypy/$f"
echo "33c584e9a70a71afd0cb7dd8ba9996720b911b3b8ed0156aea298d4487ad22c3  $tmp/$f" | sha256sum -c &&
  mkdir -p ~/.local/share/cf && tar -xjf "$tmp/$f" -C ~/.local/share/cf
uv python install --no-bin 3.13.2
uv venv --python ~/.local/share/cf/pypy3.10-v7.3.15-linux64/bin/pypy3 ~/codeforces/.venv
systemctl --user daemon-reload && systemctl --user enable --now cf-listen.socket
cf handle <your handle>
```

When Codeforces changes its versions, update `PYPY` and `CPYTHON` at the top of `cf`, `target-version` in
`home/codeforces/ruff.toml` and the commands above.

Then install the [Competitive Companion](https://chromewebstore.google.com/detail/competitive-companion/cjnmckjndlpiamhfimnnjmnckgghkjbl)
extension in the browser and pin it.

- Solutions live in `~/codeforces`. For another folder, add `"root": "<folder>"` to `~/.config/cf/config.json`
  (that file also holds the handle, so it is not stored here).
- Fetching uses socket activation on `127.0.0.1:27121`: nothing runs until the extension sends a problem, and the
  receiver exits 15 seconds later. It refuses requests from web pages (Origin, Host and Content-Type checks).
- Submitting is copy and paste on purpose: Codeforces has no submit API and its pages block scripts. Only the
  public API is used, for verdicts and the problem list; no password is involved.
- A hand-made file named like `71a.py` can be tested and submitted too; the problem is read from the name.
- Interactive problems cannot be checked against samples; try them with `python <file>` in Zed's terminal, which
  activates the folder's `.venv`.
- The folder's `ruff.toml` targets 3.10, so the editor flags newer syntax.

## VS Code (`home/.config/Code/User/settings.json`)

- Native chrome hidden, JetBrainsMono Nerd Font 18 bold, autosave after 1 s, format on save.
- **AI lockdown:** `chat.disableAIFeatures`, Copilot and inline suggestions off, GitLens AI off.
- Python: Black formatter at line length 120 comes from the project; Jupyter niceties.
- **C/C++:** clangd (`llvm-vs-code-extensions.vscode-clangd`) is the language server and default formatter;
  Microsoft's cpptools IntelliSense is **disabled** (`C_Cpp.intelliSenseEngine = "disabled"` and friends) so the
  two never fight; Code Runner compiles with `clang` / `clang++ -std=c++17`.
- `workbench.colorTheme` is absent; Omarchy writes it (it needs the `local.omarchy-theme` extension that Omarchy
  installs).
- Install extensions from `packages/vscode-extensions.txt`.

## Python formatter configuration

- `home/.config/ruff/ruff.toml` is a global fallback (line length 110, py312, rules E/F/W/I, double quotes).
  Ruff does not merge configs; a project's own `ruff.toml`/`pyproject.toml` replaces it entirely. The owner's ML
  projects use 120 columns.
- Neovim and Zed format with ruff; VS Code uses Black. Both land on near-identical output.
