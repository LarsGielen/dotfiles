# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

Read [STYLE.md](STYLE.md) before writing code — it covers shell, Lua, QML,
Python and config, and applies to the whole repo.

## What this is

Personal dotfiles for an **Arch Linux + Hyprland (Wayland)** desktop:

- `install-scripts/` — an idempotent, modular installer (bash + shellcheck).
  `tools/` holds one-off scripts run by hand (auto-login, secondary-drive setup).
- `stow/` — GNU Stow packages symlinked into `$HOME`
  (`stow/kitty/.config/kitty/` -> `~/.config/kitty/`). Nothing else lives here.
- `system/` — files installed outside `$HOME` by a module (the plymouth theme,
  keyd's `/etc` config). Copied or written with `write_root_file`, never stowed.
  Also holds `system/theme/`, the global colour system (`palettes.toml` plus the
  generator), and `system/vivaldi/` (profile export script, encrypted bundle, UI CSS) and
  `system/claude/` (Claude Code managed settings, installed to `/etc/claude-code/`,
  and user settings, copied to `~/.claude/settings.json` because Claude can't
  edit its live settings through a symlink).

The repo must live at `~/dotfiles`: `DOTFILES_DIR` is fixed, configs point into
it, and `lib/common.sh` dies when sourced from anywhere else.

## Commands

```bash
# Install (from repo root)
./install-scripts/install-all.sh                      # interactive module picker
./install-scripts/install-all.sh all                  # every module (same as --all)
dot-install base notes                                # same installer, from anywhere
./install-scripts/install-all.sh base zed docker      # specific modules
./install-scripts/install-all.sh --all --dry-run      # print actions, change nothing
# flags: --all, --dry-run, --yes/-y, --verbose/-v, --help/-h

./install-scripts/install-wsl.sh                      # terminal-only, Arch on WSL2

# Theme (from repo root)
theme switch                   # show active palette + alternatives
./system/theme/switch.sh catppuccin        # switch every app, live
python3 system/theme/generate.py --dry-run # regenerate without writing

# Lint (from repo root)
make lint     # shellcheck + shfmt on every *.sh, luac -p, py_compile
make check    # bash -n, plus a generate.py dry run (validates palettes/templates)
```

There is no test suite; `make lint`/`make check` are the only verification steps.

## Installer architecture

- **Entrypoint:** `install-all.sh` parses args, resolves the module list, and
  runs `base` first (it bootstraps git/yay/stow/hardware the others depend on).
  A failing module is reported but doesn't stop the rest.
- **Modules:** each `modules/install-<name>.sh` is standalone and runnable; the
  module name is the filename minus `install-` and `.sh`. Auto-discovered — no
  registration.
- **Base aspects:** `modules/install-base.sh` delegates to
  `modules/base/install-<aspect>.sh` in the `BASE_MODULES` order (upgrade + bootstrap →
  microcode + the machine's hardware aspects → audio/video → theme → desktop →
  shells/tools → system). That list is the install order and its grouping
  comments are part of the contract. Unlike `install-all.sh`, it stops at the
  first failing aspect.
- **Machine profiles:** `profiles/<name>.sh` sets `MACHINE_ASPECTS` (hardware
  aspects such as `nvidia`, `tunables`, `xppentablet`, `networkd`) and host
  constants like `ETH_INTERFACE`. `load_profile` picks one on first run and
  records it in `~/.local/state/dotfiles/machine`; the same name selects the
  Hyprland profile. A new machine starts from `profiles/default.sh`, which has
  no hardware aspects.
- **WSL entrypoint:** `install-wsl.sh` is the terminal-only counterpart of
  `install-base.sh` for an Arch distro under WSL2. It runs its own fixed
  `WSL_MODULES` list, resolving each aspect from `modules/wsl/` when a
  WSL-specific version exists and from `modules/base/` otherwise, and refuses to
  run outside WSL (`is_wsl`). It uses no machine profile. Desktop-only aspects — hardware, audio/video,
  hyprland, quickshell, kitty, keyboard, snapper, ufw, zram, general — are simply
  absent from the list; shared aspects that are *mostly* terminal branch on
  `is_wsl` internally (yazi skips the file-picker portal).
- **Shared library:** every script sources `lib/common.sh`, which sets
  `set -euo pipefail` and provides `install_packages`, `install_aur`,
  `flatpak_install`, `stow_config`, `write_root_file`, `run_cmd`, `run_quiet`,
  `run_progress`, `run_remote_installer`, `is_installed`, `require_cmd`,
  `is_wsl`, `prime_sudo`, `load_profile`, `info/ok/warn/die`, and for the
  entrypoints `parse_args`, `confirm` and `run_modules`. See [STYLE.md](STYLE.md)
  for what each one guarantees.
- `.shellcheckrc` disables SC1090/SC1091 for the dynamic `source` path; don't
  widen it further.

## Stow layout

Each top-level dir under `stow/` is a Stow package mirroring its target path
under `$HOME`. Use `stow_config --no-folding` for targets where programs add
their own files (`systemd-user`), so those never land in the repo. Edit files in `stow/`, never in `~/.config` — the live config is
a symlink back into this repo.

## Hyprland config (Lua, not hyprlang)

Hyprland is configured in **Lua** via `stow/hyprland/.config/hypr/hyprland.lua`,
which sets `_G.colors` and then `require("machine")`.

- `hyprland.lua` loads every `config/default/` file itself, then `machine`.
- `machine.lua` is **gitignored** and rewritten by
  `modules/base/install-hyprland.sh` from the machine profile. It requires
  `config/<profile>/_hyprland-<profile>.lua`, which holds **only** overrides;
  `hl.config` merges key by key, so an override sets just the keys it changes.
- Shared helpers live in `config/lib/` (`workspaces.dual` for the two-monitor
  workspace rules).
- `_G.colors` comes from the generated `hypr/colors.lua`, so border colours
  follow the global palette.

## Theme system

`system/theme/palettes.toml` is the single source of truth for colours.
`system/theme/generate.py` fills the templates in `system/theme/templates/` with the active
palette; `theme switch <palette>` (`system/theme/switch.sh`) activates one across the running session.

- **Adding a program:** drop a template in `system/theme/templates/` and add one line
  to the `[outputs]` table in `palettes.toml` mapping it to its destination. No
  Python changes.
- Placeholders: `{{accent}}` (`#fabd2f`), `{{accent:rgb}}` (`rgb(fabd2f)`, the
  only colour form Hyprland parses), `{{accent:50}}` (`#fabd2f80`, alpha
  percent), `{{accent:mix45}}` (45% toward base), plus `{{name}}`, `{{label}}`
  and `{{banner}}`. An unknown key or filter is a hard error naming the
  template, and nothing is written unless every template renders.
- Every palette carries a `[ui]` block (semantic: `base`/`mantle`/`surface`/…)
  and a full 16-colour `[ansi]` block. Both are mandatory; a missing key is a
  hard error rather than a silently black widget.
- Zed's syntax highlighting maps to the **ANSI** colours, so a new palette only
  needs the 16 values terminal themes already publish. Its theme is always named
  `"Dotfiles Dark"` — only the contents change, so `settings.json` never needs
  patching.
- starship has no include mechanism, so the whole `starship.toml` is the
  template. Starship lowercases style tokens, so its palette names are
  snake_case, not the camelCase used elsewhere.
- Every output holds only the **active** palette, so all of them are gitignored.
  A fresh clone gets them from `modules/base/install-theme.sh`, which runs before
  the hyprland/quickshell/kitty/starship aspects.
  `~/.local/state/dotfiles/theme` records the choice.
- The generator skips unchanged files, so re-running doesn't churn mtimes or
  bounce quickshell.
- quickshell, Zed and starship each notice their own file changing. Hyprland and
  kitty need an explicit nudge, which `switch.sh` does (`hyprctl reload`,
  `pkill -SIGUSR1 kitty`).
