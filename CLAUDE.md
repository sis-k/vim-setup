# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a personal editor configuration repository containing:
- `nvim/` — Neovim config based on [LazyVim](https://lazyvim.github.io/) starter template
- `vim/.vimrc` — Legacy Vim config (YouCompleteMe, fzf, NERDTree)
- `tmux/.tmux.conf` — tmux config (vi keys, mouse, image passthrough, tpm)
- `kitty/kitty.conf` — Optional Kitty config (UbuntuSansMono Nerd Font 12 pt, F11 fullscreen)
- `bootstrap_nvim.py` — Automated Neovim setup script
- `bootstrap_vim.py` — Automated Vim setup script
- `bootstrap_tmux.py` — Automated tmux setup script
- `bootstrap_kitty.py` — Optional Kitty install and config symlink script
- `nerd_font.py` — Shared helper used by the nvim and kitty bootstraps to check for and download a Nerd Font from the latest Nerd Fonts release

## Neovim Architecture

The nvim config follows the LazyVim structure:

- `init.lua` — Entry point; bootstraps lazy.nvim and loads `config.lazy`
- `lua/config/lazy.lua` — Plugin manager setup; imports LazyVim defaults + local `plugins/`
- `lua/config/options.lua` — Vim options loaded before plugins (4-space indent, snacks picker, autoformat off, diagnostics disabled by default)
- `lua/config/keymaps.lua` — Custom keymaps loaded on `VeryLazy` event
- `lua/config/autocmds.lua` — Custom autocmds (none currently)
- `lua/config/notebook.lua` — Loaded from `init.lua`. Shows `.ipynb` files as read-only `# %%` Python through `uvx jupytext`, exports scripts with `:NbScript [path]` (never overwrites), starts JupyterLab from the project root with `:NbServe` through `uv run --with jupyterlab`, and stops it with `:NbStop`
- `bin/debugpy-adapter` — Wrapper that runs the Python debug adapter through `uvx`
- `lua/plugins/` — Custom plugin specs; each file returns a lazy.nvim spec table
  - `example.lua` — Template/reference file (skipped via early `return {}`)
  - `mason.lua` — Explicit Mason `ensure_installed` for extra formatters/linters
  - `python.lua` — Points `dap-python` at `bin/debugpy-adapter`; the debugged program runs on the project's interpreter (`$VIRTUAL_ENV`, `$CONDA_PREFIX`, or a venv folder such as `.venv`). Launch configs run from Neovim's working directory (debugpy would use the script's folder); the extra `file (cwd: file's folder)` config runs from the script's folder
  - `dap.lua` — `<leader>dd` debug mode: single keys step, continue and set breakpoints until `<Esc>`, with a hint line at the bottom right; movement keys (`hjkl`, arrows, page and scroll keys) stay in the mode, any other key leaves it and runs as usual. Not which-key's loop mode, which replays an unknown key as `<leader>d<key>` (`<Up>` became `d<Up>`)
  - `dashboard.lua` — Shows a quote of the day in the snacks.nvim dashboard header, fetched in the background and cached for the day
  - `whichkey.lua` — Names the `<leader>j` notebook group in which-key
  - `cpp.lua` — `cmake-tools.nvim` keys, pickers that only select (a configure preset also selects its build preset), `clangd --query-driver` for cross-compilers on `PATH`, neocmake without parsing the files of `find_package()` packages (faster with big SDKs; package names still complete), and a `gdbserver` debug config through gdb's own DAP mode
  - `diffview.lua` — [diffview+](https://github.com/dlyongemallo/diffview-plus.nvim), the maintained fork of diffview.nvim: changed-file panel with side-by-side diffs, file history and a 3-way merge tool (`g?` inside a view lists its keys)
  - `images.lua` — Enables the snacks.nvim image module (kitty graphics protocol): image files and inline markdown images render in the buffer (needs ImageMagick, plus `mmdc` for mermaid blocks; under tmux needs `allow-passthrough on`), and sets `conceallevel=2` for markdown only when the terminal supports images (kitty, ghostty, wezterm; `:checkhealth snacks` shows detection)
  - `colorscheme.lua` — Sets the colorscheme via LazyVim opts (Neovim built-in `default`)

## LazyVim Extras Enabled

Configured in `lazyvim.json`: luasnip, dap.core, dap.nlua, overseer, clangd, cmake, git, markdown, python, treesitter-context, gitui, project.

## Formatting

Lua files use [stylua](https://github.com/JohnnyMorganz/StyLua) with settings from `stylua.toml`:
- 4-space indentation, 120 column width

To format: `stylua nvim/`

## Adding Plugins

Create a new file in `nvim/lua/plugins/` returning a lazy.nvim spec table. All files in that directory are auto-loaded. Use `example.lua` as a reference (it is ignored at runtime).

## Bootstrap

The scripts require Python 3.10+; Neovim, Vim, and tmux setup also use `git`. Run from the repo root.

**Neovim** — `bootstrap_nvim.py`:
1. Checks and optionally installs system dependencies (`--install-deps`)
2. Downloads the latest Neovim release to `~/.local/opt/nvim` (binary plus its runtime files) and links `~/.local/bin/nvim` to it; skipped if `nvim` is already on `PATH`
3. Symlinks `nvim/` → `~/.config/nvim` (backs up any existing config)
4. Pre-installs all plugins headlessly via `Lazy! restore` (pinned to `lazy-lock.json`)
5. Checks for UbuntuSansMono Nerd Font (LazyVim icons); `--install-deps` downloads it to the user font folder. Skipped over SSH, where the font belongs on the local machine

```bash
python3 bootstrap_nvim.py                         # check deps, install everything
python3 bootstrap_nvim.py --install-deps          # also auto-install missing deps
python3 bootstrap_nvim.py --config-dir /tmp/test  # use alternate config dir
```

System deps are declared in the `DEPS` list at the top of the script — update it when adding plugins that require new binaries. A dep with no package for a manager can set `install_script`, which `--install-deps` runs instead: `uv` (needed by the Python debugger and the notebook commands) has no apt package, so it uses uv's official installer there, and its binary lands in `~/.local/bin`. Clipboard dep is selected automatically based on `$WAYLAND_DISPLAY` (xclip vs wl-clipboard).

**Vim** — `bootstrap_vim.py`:
1. Installs Vim via the system package manager if missing
2. Symlinks `vim/.vimrc` → `~/.vimrc` (backs up any existing file)
3. Clones fzf to `~/.fzf`, builds the binary, generates `~/.fzf.bash`
4. Symlinks `~/.vim/pack/plugins/start/fzf` → `~/.fzf` (single clone for both)
5. Installs `fzf.vim` and `NERDTree` as Vim 8 native packages

```bash
python3 bootstrap_vim.py                          # install everything
python3 bootstrap_vim.py --vimrc /tmp/test-vimrc  # use alternate vimrc path
```

Add new Vim plugins to the `PACKAGES` list at the top of the script. YouCompleteMe requires [manual installation](https://github.com/ycm-core/YouCompleteMe#installation).

**tmux** — `bootstrap_tmux.py`:
1. Checks and optionally installs tmux (`--install-deps`)
2. Clones or updates tpm to `~/.tmux/plugins/tpm`
3. Symlinks `tmux/.tmux.conf` → `~/.tmux.conf` (backs up any existing file)
4. Installs all tpm plugins headlessly

```bash
python3 bootstrap_tmux.py                               # install everything
python3 bootstrap_tmux.py --install-deps                # also auto-install tmux
python3 bootstrap_tmux.py --tmux-conf /tmp/test.conf    # use alternate conf path
```

**Kitty (optional)** — `bootstrap_kitty.py`:
1. Requires Kitty (on PATH, or a `kitty.app` in `/Applications`, `~/Applications` or `~/.local`), or installs it with `--install-deps` (apt/dnf/pacman; brew on macOS, where Kitty is a cask)
2. Checks the configured font using `fc-list` when available; `--install-deps` downloads it if it's a Nerd Font listed in `nerd_font.ARCHIVES`
3. Symlinks `kitty/kitty.conf` into Kitty's config dir: `$KITTY_CONFIG_DIRECTORY`, else `$XDG_CONFIG_HOME/kitty`, else `~/.config/kitty`
4. Preserves existing files and unrelated symlinks as `.bak`, `.bak.1`, etc.; an existing correct symlink is unchanged

```bash
python3 bootstrap_kitty.py
python3 bootstrap_kitty.py --install-deps
python3 bootstrap_kitty.py --kitty-conf /tmp/test-kitty.conf
```

This script doesn't depend on the other bootstraps. The bundled font is UbuntuSansMono Nerd Font, 12 pt; F11 toggles fullscreen. To switch to another Nerd Font, change `font_family` and add its release archive to `ARCHIVES` in `nerd_font.py`.

## Mason Packages (nvim)

LazyVim extras auto-manage their own LSPs and DAP adapters via Mason (e.g., `pyright` from `lang.python`, `clangd` from `lang.clangd`). The Python debug adapter is the exception: it runs through `uvx`, not Mason. Additional tools (formatters, linters) are pinned explicitly in `lua/plugins/mason.lua` via `ensure_installed`. Add entries there when a new formatter or linter is needed.

## C++ and Cross-Compiling

- Keep `cpp.lua` general: nothing tuned to one project or toolchain. Projects configured by hand use a `CMakeUserPresets.json` or `<leader>mG` options rather than global kits.
- cmake-tools configures as soon as a preset, kit or build type is picked, doesn't pick a build preset when the configure preset changes, and won't replace a `compile_commands.json` link to another build folder. `cpp.lua` works around all three: picking only selects and points at the matching build folder, and `<leader>mg`, `<leader>mG` or `<leader>mb` configures. Kit builds go to `out/<kit>/<build type>`, so switching kits never builds in a folder made with another compiler.
- The `gdbserver` debug config runs `gdb --interpreter=dap` (gdb 14+ built with Python), so no debug adapter is downloaded. Arm's `arm-none-eabi-gdb` has no Python, so use `gdb-multiarch` for cross targets. gdb stops where the program is waiting when it connects, so the first continue runs to the first breakpoint.
- Bare-metal debugging stays in Keil and Arm Development Studio.

## Key Custom Bindings (nvim)

- `<leader><arrows>` — Window navigation
- `<S-PageUp/Down>` — Buffer prev/next
- `<leader>cy` / `<leader>cY` — Copy full/relative path to clipboard
- `<leader>gv` / `<leader>gV` / `<leader>gq` — Diffview: working-tree changes / current file history (line history in visual mode) / close
- `<leader>ut` — Toggle the treesitter context header
- `<leader>cp` — Markdown: toggle the live browser preview (markdown-preview.nvim, LazyVim default; also renders mermaid)
- `<leader>dd` — Debug mode: then `c` continue, `O` step over, `i` step into, `o` step out, `C` run to cursor, `b` breakpoint, `t` terminate; `<Esc>` leaves
- `<leader>m` — CMake: configure (`g`, `G` with options), build (`b`), clean (`c`), stop (`x`), and select a configure preset and its build preset (`p`), a build preset (`P`), kit (`k`), build type (`t`) or target (`T`)
- `<leader>oo` / `<leader>or` — Run a project task, or enter a command if the project has none / always enter a command (Overseer)
- `<leader>je` / `<leader>js` / `<leader>jq` — Export notebook to a script / serve notebooks in JupyterLab (again to reopen the page) / stop the server
