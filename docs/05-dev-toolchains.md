# 05 — Development toolchains

## C / C++ (clang first)

- **clang is the default compiler** in every editor integration: Neovim `<leader>r` (C), VS Code Code Runner
  (`clang`, `clang++ -std=c++17`), clangd as language server. `clang` is in `packages/pacman.txt` (not part of Omarchy
  4.6's base set); gcc comes with `base-devel` but is not used by any mapping.
- `home/.clang-format` (copied to `~/.clang-format`): Google base, 4-space indent, Allman braces, 110 columns,
  C++17, pointer alignment left, `SortIncludes` on with `IncludeBlocks: Preserve`, no short functions on one
  line. clangd, Neovim (conform), VS Code and Zed all pick it up by searching upward from the file.
- clangd runs with `--header-insertion=never` in Neovim so it does not add includes by itself.
- VS Code: Microsoft cpptools IntelliSense is turned **off** in settings so it does not conflict with clangd.
- OpenMP: package `openmp`; compile with `clang -fopenmp file.c -o file`.
- MPI: package `openmpi` (`mpicc`, `mpirun`).

### Assembly (16-bit DOS exercises)

- Packages: `nasm`, `dosbox` (pacman list). The AFD debugger is expected inside the DOSBox mount.
- Neovim: `<leader>r` on an `.asm` file assembles to a `.com` with nasm and runs it in DOSBox fullscreen;
  `<leader>d` runs it under `afd`. Both are defined in `home/.config/nvim/lua/config/keymaps.lua`.

## Python (uv)

- Everything uses `uv`; projects live in their own `.venv`. `requires-python >= 3.12`.
- Global ruff fallback: `home/.config/ruff/ruff.toml` (110 columns); projects override it.
- Notebooks: VS Code Jupyter or Neovim molten (`:MoltenInit AI`, kernel named `AI`). Packages `python-ipykernel`,
  `python-jupyter-client`, `python-pynvim` support molten.

### GPU PyTorch and TensorFlow

Reference: `python/uv-gpu-pyproject.example.toml`. Key points:

- PyTorch comes from the CUDA wheel index through `[[tool.uv.index]]` named `pytorch`
  (`https://download.pytorch.org/whl/cu126`, `explicit = true`) and `[tool.uv.sources]` for `torch`,
  `torchvision`, `torchaudio`. `index-strategy = "unsafe-best-match"` lets uv mix PyPI and the PyTorch index.
  Pick the CUDA tag (cu126, cu128, ...) that the installed NVIDIA driver supports (`nvidia-smi` shows the
  maximum).
- TensorFlow uses the pip extra `tensorflow[and-cuda]`. The wheel does not search
  `site-packages/nvidia/*/lib`, so it silently falls back to CPU. `python/_tf_cuda_preload.py` plus
  `python/_tf_cuda_preload.pth` fix that: copy both into the venv's `site-packages`
  (`<project>/.venv/lib/python3.X/site-packages/`). The `.pth` file imports the module on interpreter start; it
  installs an import hook that preloads the pip CUDA libraries just before `import tensorflow`. Nothing else is
  affected. Redo this after recreating the venv.
- Verify:

  ```bash
  uv run python -c "import torch; print(torch.cuda.is_available(), torch.version.cuda)"
  uv run python -c "import tensorflow as tf; print(tf.config.list_physical_devices('GPU'))"
  ```

  Both must report the GPU. `uv sync` in each project creates the venv.
- Large datasets stay out of git (the owner moved big data to a different machine; some repos use Git LFS:
  `git lfs install`, then `git lfs pull`).

## Go, Rust, JavaScript

- `go` + `gopls` (pacman), `rustup` (run `rustup default stable`; Neovim's config points rust-analyzer at
  `/usr/lib/rustup/bin/rust-analyzer`, the rustup proxy).
- `node` (`nodejs`, in Omarchy's base set), `npm` and `gh` (`github-cli`) come from pacman. So do the coding tools
  Omarchy 4.6 turned from mise tools into packages (`uv`, `playwright-cli`; the owner removed `pi-coding-agent`, see `08`).

## mise: keep it installed

The owner removed mise on 2026-11-21 (its lazy tools downloaded slowly). That broke the upgrade to 4.6 on
2026-12-05: several migrations call `mise` without checking for it, so `omarchy update` stopped with
`mise: command not found` and left about a hundred migrations pending. It is installed again (`mise-bin`) and stays.

- 4.6 declares no tools in `/etc/mise/conf.d/omarchy-tools.toml`, so an installed mise downloads nothing by itself.
- The folder `~/.local/share/mise` must exist: `mise uninstall`, which one migration runs, fails without it.
- No `mise activate` line is in `.zshrc`. Omarchy's session environment puts mise's shims on `PATH` ahead of system
  binaries, so a tool you install with `mise use -g` wins over the pacman copy.

To repair the same failure elsewhere: `sudo pacman -S mise-bin && mkdir -p ~/.local/share/mise && omarchy update`.

## GitHub release downloads

In November 2026, GitHub **release assets** (`release-assets.githubusercontent.com`, also
`raw.githubusercontent.com`; Fastly, IPv4 only) were throttled on the owner's connection to about 30 KB/s **per
connection**, while github.com, `git clone`, `codeload` tarballs and the Arch mirror were fast. A single re-test on
2026-12-05 got about 1.9 MB/s from a release asset, so the throttle may be gone. The workaround stays because it
costs nothing; 16 parallel connections had measured ~550 KB/s during the throttle. It covers AUR `-bin` packages
(`pdfcraft-bin`, `vesktop-bin`), which download from GitHub releases:

- `home/.config/pacman/makepkg.conf` (makepkg reads `~/.config/pacman/makepkg.conf` after `/etc/makepkg.conf`)
  replaces only the `http`/`https` entries of `DLAGENTS` with `~/.local/bin/makepkg-dlagent %o %u`.
- `home/.local/bin/makepkg-dlagent` sends `github.com/*/releases/download/*`, `objects.githubusercontent.com`,
  `release-assets.githubusercontent.com` and `raw.githubusercontent.com` URLs to `aria2c -x16 -s16`, falls back to
  curl if aria2c fails, and runs makepkg's stock curl command for every other URL. Needs `aria2` (pacman.txt).
- yay and `omarchy pkg aur add` build through makepkg, so both use it. Undo by deleting the two files.

Check the speed with `curl -4 -o /dev/null -r 0-2999999 -w '%{speed_download}\n' -L <release-url>` before assuming
it is the network.
