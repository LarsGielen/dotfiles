# Hyprland Dotfiles

Personal dotfiles for an **Arch Linux + Hyprland (Wayland)** desktop, with a
modular installer, GNU Stow for config symlinks, and a colour system that
themes every app from one palette file.

Hyprland · quickshell · kitty · zsh + starship · yazi · Zed

## Install

Needs a working Arch install with `git` and an internet connection. The repo
expects to live at `~/dotfiles`.

```bash
git clone https://github.com/larsgielen/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install-scripts/install-all.sh            # interactive module picker
```

Other forms:

```bash
./install-scripts/install-all.sh --all              # everything
./install-scripts/install-all.sh base zed docker # specific modules
./install-scripts/install-all.sh --all --dry-run    # print actions, change nothing
```

Flags: `--all`, `--dry-run`, `--yes/-y`, `--verbose/-v`, `--help/-h`.

`base` always runs first and sets up the desktop itself — hardware, audio,
video, Hyprland, quickshell, kitty, zsh, and the theme. On first run it asks for
a machine profile (`install-scripts/profiles/`: `pc`, `work`, or `default` for a
new machine), which decides the hardware aspects and the Hyprland overrides.
Everything else is optional: `agents`, `blender`, `chat`, `docker`, `gaming`,
`gimp`, `godot`, `notes`, `obs`, `plymouth`, `protonvpn`, `python`,
`qemu`, `rclone`, `shotcut`, `unity`, `vivaldi`, `zed`.

Every script is idempotent — re-run the installer any time to pick up changes.

### WSL2

`install-wsl.sh` is the terminal-only half of the same installer, for an Arch
distro under WSL2. It reuses the shell-level base aspects and skips everything
that needs a GPU, a display or a login session:

```bash
./install-scripts/install-wsl.sh              # same flags as install-all.sh
```

It writes `/etc/wsl.conf` (systemd, `/mnt` metadata, default user), so the
first run ends with a `wsl --shutdown` from Windows. Optional modules still go
through the normal entrypoint: `./install-scripts/install-all.sh python`.

## Theme

`system/theme/palettes.toml` holds every palette and is the single source of truth for
colours. Switching regenerates each app's colours and reloads it live:

```bash
theme switch              # show the active palette and the alternatives
./system/theme/switch.sh catppuccin   # switch everything
```

Ships with `gruvbox` (default) and `catppuccin`. Add a palette by copying a
`[palettes.*]` block and filling in its `[ui]` and `[ansi]` colours.

## Claude Code

`system/claude/managed-settings.json` is installed root-owned to
`/etc/claude-code/` by the `agents` module, so Claude can't loosen it and no
user or project setting overrides it. JSON takes no comments, so the reasoning
lives here:

- **File tools** (Read/Edit/Write) only reach the working directories: the
  folder Claude starts in plus any added with `--add-dir` / `/add-dir`. The
  `deny` list is a second net for credential stores, in case a broad directory
  such as `~` is ever added.
- **Shell commands** run in the bubblewrap sandbox, which fails closed and has
  no unsandboxed escape hatch. It hides all of `~` except the project and the
  toolchain folders in `allowRead`, other programs' files in `/tmp` (Claude's
  own `$TMPDIR` stays usable), and removable or extra drives under `/mnt`,
  `/media` and `/run/media`. It writes only to the project, `$TMPDIR`
  and the package caches in `allowWrite`. `allowManagedReadPathsOnly` stops a
  cloned repo's `.claude/settings.json` from re-opening paths.
- Because the sandbox contains them, sandboxed commands run without a prompt.
- **Network** from the sandbox reaches the listed GitHub and package-registry
  domains; anything else prompts.
- Commands that need your credentials (`git push` over SSH, `gh`) can't run
  inside the sandbox; run them yourself.

Give a project access to another folder with `claude --add-dir <path>`, or
persistently with `permissions.additionalDirectories` in its
`.claude/settings.local.json`.

`system/claude/settings.json` holds your user settings. Allow rules for
`sed -i` and `python3` aren't there on purpose: auto mode suspends interpreter
wildcards and still asks before in-place edits, so they would never apply. It
is copied to `~/.claude/settings.json`, not
symlinked: Claude can edit the repo copy, but a change only goes live once you
review it and run `dot-install agents`.

## Layout

| Path | What |
| --- | --- |
| `install-scripts/` | the installer — entrypoint, shared library, per-app modules, and one-off `tools/` |
| `stow/` | configs, symlinked into `$HOME` by GNU Stow |
| `system/` | files the installer puts outside `$HOME` (plymouth, keyd), plus `theme/` (palettes, templates, generator) and `vivaldi/` (browser profile export and UI CSS) |

Edit configs in `stow/`, never in `~/.config` — the live files are symlinks back
into this repo.

Generated files (the per-app theme output, and the Hyprland machine profile) are
gitignored; the installer recreates them.

## Contributing

[STYLE.md](STYLE.md) is the style guide for all code here.
[CLAUDE.md](CLAUDE.md) describes the architecture. Before committing shell
changes:

```bash
make lint check
```
