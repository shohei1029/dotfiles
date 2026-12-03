# AGENTS.md

This file provides guidance to AI coding agents (Codex, Claude Code, etc.) when working with code in this repository. `CLAUDE.md` just imports this file — edit here only.

## Overview

Personal dotfiles for **macOS, WSL, and native Linux (Ubuntu)**. A single set of
config files is symlinked into `$HOME`; platform differences are handled at
runtime, not by maintaining separate trees.

## Common commands

| Command | What it does |
| --- | --- |
| `make deploy` | Symlink dotfiles into `$HOME` (the core operation) |
| `make init` | Install Homebrew, run `brew bundle`, set up tmux tpm |
| `make brew` | Run `brew bundle --file=Brewfile` only |
| `make install` | `update` → `preflight` → `deploy` → `init`, then exec zsh |
| `make preflight` | Show how many interactive prompts (y/n, sudo password) are coming |
| `make update` | `git pull origin <current-branch>` |
| `make min_deploy` | Deploy only the lightweight `min_sets/` configs (for servers) |
| `make help` | List all targets (default goal) |
| `make clean` | Remove the deployed symlinks from `$HOME` |

`install.sh` is the bootstrap entry point for a fresh machine (clone/tarball →
`make deploy init`). It deliberately skips `make update` and `make brew` because
the repo was just fetched and `init` installs brew itself.

## Architecture

**Deploy via symlink (Makefile).** `deploy` globs `.??*` + `bin` (the
`CANDIDATES`/`DOTFILES`/`EXCLUSIONS` vars), then `ln -sfnv` each into `$HOME`.
`.config/nvim` is symlinked separately because `.config` is in `EXCLUSIONS`
(globbing the whole `.config` dir didn't work reliably). Single-file links
(`karabiner.json`, `.ssh/config`) move a pre-existing real file to
`.bak.<timestamp>` instead of letting `ln -f` delete it — apps like Karabiner
write their GUI edits to that file. Editing a file here is
editing the live config — no copy step.

**Neovim config is Lua + lazy.nvim.** Entry point is `.config/nvim/init.lua`,
which loads `lua/config/{options,keymaps,lazy}.lua`; `lazy.lua` bootstraps
lazy.nvim into `stdpath("data")/lazy` (outside the repo, so plugin sources never
dirty the tree — unlike the old dein setup, which cloned into the repo) and
auto-imports every spec under `lua/plugins/`. Add a plugin by dropping a new
`lua/plugins/<name>.lua` returning a spec table; `lazy-lock.json` is git-ignored (each machine tracks latest plugin versions).
Language tooling is LSP-based: mason installs servers, `nvim-lspconfig` wires
them, `conform.nvim` formats and `nvim-lint` lints (replacing the old
deoplete/ale stack). nvim-treesitter is pinned to the `master` branch (the
`main` branch drops the `nvim-treesitter.configs` API this config uses).

**`.zshrc` / `.bashrc` deploy as stubs, not symlinks (`STUBS` var).** Because
tools routinely append (`>> ~/.zshrc`) machine-specific paths, symlinking those
two would let the appends flow through the link and dirty the tracked repo file.
Instead `deploy` writes a small real file in `$HOME` that just
`source`s the repo copy; tool appends land there (repo stays clean).
The stub is generated only when missing — an existing non-symlink file (with
tool appends) is kept, and only gets a `source` line appended if it lacks one
(e.g. a pre-existing `~/.zshrc` or Ubuntu's skel `~/.bashrc`); a leftover
symlink is replaced.
`make clean` removes only stubs it recognizes (symlink or the
`# Auto-generated stub.` header), never a hand-edited real file. Machine-local
settings still belong in `~/.zshrc.local` / `~/.bashrc.local`.

**OS detection lives in `.zshrc`, not in the deploy step.** `.zshrc` is the
shared config. At the bottom it runs `uname -s` (and greps `/proc/version` for
`microsoft|wsl`) to pick `_os` ∈ {mac, wsl, linux}, then sources
`~/.zshrc.<os>`. Finally it sources `~/.zshrc.local` (git-ignored, machine-
specific). **Add OS-specific settings to the relevant `.zshrc.<os>` file**, not
behind inline conditionals.

**Homebrew bootstrapping order matters in `.zshrc`.** The `brew shellenv` loop
(handles both `/opt/homebrew` and Linuxbrew paths) must run *before* the
antidote block, which depends on `brew`. Don't reorder these.

**zsh plugins via antidote** (migrated from zplug). Plugin list is
`.zsh_plugins.txt`; the static bundle `.zsh_plugins.zsh` is regenerated
automatically when the list changes and is git-ignored. Prezto modules load
through the `getantidote/use-prezto` bridge; module order in the list follows
dependencies (`helper` first). Prompt is prezto's `seraph` theme from
`shohei1029/xiang`.

**`init.sh` is the environment installer.** The official Homebrew installer
covers both macOS and Linux, so a single path installs Homebrew (Linux/WSL also
installs zsh first and `chsh`es to it, since the default login shell is bash),
runs `brew shellenv`, then `brew bundle` — the same `Brewfile` works everywhere. Finally it clones tmux's
tpm. Keep it idempotent (`set -e`, guard every install with a `command -v`
check).

**All user input happens up front.** `preflight.sh` prints how many prompts are
coming; `init.sh` asks for the sudo password once (`sudo -v`, kept alive in the
background), runs the Homebrew installer with `NONINTERACTIVE=1`, and prints a
✅ "safe to walk away" line before the long unattended part. The prompt
conditions live in `etc/init/prompts.sh`, shared by preflight, `init.sh` and
`deploy` — when adding a new interactive step, add its check there so the count
stays accurate.

## Conventions

- **Secrets** go in `.env` (git-ignored); `.env.example` is the template.
- **espanso** config lives in `.config/espanso/`; `deploy` symlinks the whole
  dir to `~/Library/Application Support/espanso` (macOS) or `~/.config/espanso`
  (Linux), moving any pre-existing real dir to `.bak.<timestamp>`. Snippets with
  personal info (email addresses etc.) go in `match/private.yml` (git-ignored;
  template `private.yml.example`) — never in `base.yml`, since this repo is public.
- **`min_sets/`** holds standalone minimal vim/zsh/bash/tmux configs for
  servers where the full setup is overkill — keep them dependency-free.
- **`bin/`** is symlinked onto `PATH`. Most files are vendored iTerm2
  utilities (`it2*`, `imgcat`); custom scripts are macOS-specific app wrappers.
- **`word/`** holds Microsoft Word for Mac settings (macOS-only), managed by
  export/import — NOT symlink — via `bin/word-settings`. Word's plist is
  `cfprefsd`-cached and `Normal.dotm` is rewritten while Word runs, so a symlink
  would be overwritten or corrupted. `Normal.dotm` carries the keybindings
  (shortcuts), styles, macros, and AutoText; only allowlisted plist keys
  (`PLIST_KEYS` in the script) are captured — window positions / recent files
  are intentionally excluded. `make deploy` never touches it. See
  `word/README.md`.
- Comments throughout are a mix of Japanese and English; match the surrounding
  file when editing.
