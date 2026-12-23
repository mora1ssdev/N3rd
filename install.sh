#!/usr/bin/env bash
#
# N3rd installer - copies the dotfiles into $HOME.
#
# Usage: ./install.sh [options]
#
# Options:
#   -y, --yes            Do not ask for confirmation.
#       --dry-run        Show what would be done, without changing anything.
#       --no-wallpapers  Do not copy the wallpapers to ~/Pictures/wallpapers.
#   -h, --help           Show this help.
#
# Existing files are never deleted: they are backed up first to
#   ~/.local/share/n3rd/backups/<timestamp>/

set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$REPO_DIR/.config"
WALLPAPER_SRC="$REPO_DIR/wallpapers"

BACKUP_DIR="$HOME/.local/share/n3rd/backups/$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
ASSUME_YES=0
INSTALL_WALLPAPERS=1

# ---------------------------------------------------------------- helpers ----

say()  { printf '%s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

run() {
    if (( DRY_RUN )); then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# backup_path <path> <relative-name>
# Copies an existing file/directory/symlink into the backup directory.
backup_path() {
    local path="$1" rel="$2"
    [[ -e "$path" || -L "$path" ]] || return 0

    local dest="$BACKUP_DIR/$rel"
    if (( DRY_RUN )); then
        printf '[dry-run] backup %s -> %s\n' "$path" "$dest"
        return 0
    fi

    mkdir -p -- "$(dirname -- "$dest")"
    cp -a -- "$path" "$dest"
}

# install_file <src> <dst> <relative-name>
install_file() {
    local src="$1" dst="$2" rel="$3"

    if [[ -e "$dst" || -L "$dst" ]]; then
        backup_path "$dst" "$rel"
    fi

    if (( DRY_RUN )); then
        printf '[dry-run] install %s -> %s\n' "$src" "$dst"
    else
        install -D -m 0644 -- "$src" "$dst"
    fi
}

# ---------------------------------------------------------------- options ----

usage() {
    cat <<'EOF'
N3rd installer - copies the dotfiles into $HOME.

Usage: ./install.sh [options]

Options:
  -y, --yes            Do not ask for confirmation.
      --dry-run        Show what would be done, without changing anything.
      --no-wallpapers  Do not copy the wallpapers to ~/Pictures/wallpapers.
  -h, --help           Show this help.

Existing files are never deleted: they are backed up first to
  ~/.local/share/n3rd/backups/<timestamp>/
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -y|--yes)         ASSUME_YES=1 ;;
        --dry-run)        DRY_RUN=1 ;;
        --no-wallpapers)  INSTALL_WALLPAPERS=0 ;;
        -h|--help)        usage; exit 0 ;;
        *)                die "unknown option: $1 (see --help)" ;;
    esac
    shift
done

[[ -d "$CONFIG_SRC" ]] || die "missing $CONFIG_SRC - run this script from the repository"

# ------------------------------------------------------------ environment ----

if command -v Hyprland >/dev/null 2>&1; then
    ver="$(Hyprland --version 2>/dev/null | head -n1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1 || true)"
    if [[ -n "${ver:-}" ]]; then
        major="${ver%%.*}"
        rest="${ver#*.}"
        minor="${rest%%.*}"
        if (( major == 0 && minor < 55 )); then
            warn "Hyprland $ver detected. The Lua config (hyprland.lua) needs Hyprland >= 0.55."
        else
            say "Hyprland $ver detected."
        fi
    fi
else
    warn "Hyprland not found in PATH. The config is written for Hyprland >= 0.57 (Lua)."
fi

# Programs used by the shipped configs. This is only a warning: the dotfiles
# still install fine, but some features (bar, launcher, wallpaper, binds...)
# will not work until the packages are installed.
missing_deps=()
for cmd in alacritty fish gsettings quickshell rofi waypaper hyprpaper \
           nemo firefox btop hx hyprshot hyprpolkitagent playerctl wpctl \
           brightnessctl starship; do
    command -v "$cmd" >/dev/null 2>&1 || missing_deps+=("$cmd")
done
if (( ${#missing_deps[@]} > 0 )); then
    warn "missing commands used by the config: ${missing_deps[*]}"
    warn "install them (see README.md), otherwise some features will not work."
fi

say ""
say "N3rd installer"
say "  dotfiles   : $CONFIG_SRC -> $HOME/.config"
if (( INSTALL_WALLPAPERS )); then
    say "  wallpapers : $WALLPAPER_SRC -> $HOME/Pictures/wallpapers"
fi
say "  backups    : $BACKUP_DIR"
say ""

if (( ! ASSUME_YES )) && [[ -t 0 ]]; then
    read -r -p "Proceed? [y/N] " answer
    [[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]] || { say "Aborted."; exit 0; }
fi

# ----------------------------------------------------------- copy configs ----

while IFS= read -r -d '' src; do
    rel="${src#"$CONFIG_SRC"/}"
    install_file "$src" "$HOME/.config/$rel" ".config/$rel"
done < <(find "$CONFIG_SRC" \( -type f -o -type l \) -print0)

# The legacy hyprland.conf is ignored by Hyprland when hyprland.lua exists and
# hyprlang is gone since 0.57, so move it out of the way (it is backed up).
LEGACY_CONF="$HOME/.config/hypr/hyprland.conf"
if [[ -e "$LEGACY_CONF" || -L "$LEGACY_CONF" ]]; then
    say "Legacy hyprland.conf found - backing it up and removing it."
    backup_path "$LEGACY_CONF" ".config/hypr/hyprland.conf"
    run rm -f -- "$LEGACY_CONF"
fi

# -------------------------------------------------------------- wallpapers ----

if (( INSTALL_WALLPAPERS )) && [[ -d "$WALLPAPER_SRC" ]]; then
    while IFS= read -r -d '' src; do
        name="$(basename -- "$src")"
        install_file "$src" "$HOME/Pictures/wallpapers/$name" "Pictures/wallpapers/$name"
    done < <(find "$WALLPAPER_SRC" -type f -print0)
fi

# ---------------------------------------------------------------- validate ----

HYPR_CFG="$HOME/.config/hypr/hyprland.lua"
if (( ! DRY_RUN )) && [[ -f "$HYPR_CFG" ]]; then
    if command -v luac >/dev/null 2>&1; then
        if luac -p "$HYPR_CFG"; then
            say "Lua syntax OK."
        else
            warn "Lua syntax check failed for $HYPR_CFG"
        fi
    fi

    if command -v Hyprland >/dev/null 2>&1; then
        if Hyprland --verify-config -c "$HYPR_CFG" 2>&1 | grep -q "config ok"; then
            say "Hyprland config OK."
        else
            warn "Hyprland reported problems in $HYPR_CFG (run: Hyprland --verify-config -c $HYPR_CFG)"
        fi
    fi
fi

# ----------------------------------------------------------------- summary ----

say ""
if (( DRY_RUN )); then
    say "Dry run finished - nothing was changed."
else
    say "Done. Your previous files (if any) are in: $BACKUP_DIR"
fi
say ""
say "Next steps:"
say "  1. Install the packages listed in README.md (alacritty, fish, quickshell,"
say "     hyprpaper, rofi, waypaper, btop, helix, nemo, firefox, vesktop, ...)."
say "  2. Edit ~/.config/hypr/hyprland.lua: the monitor and tablet lines are the"
say "     original author's hardware - adjust them to yours (hyprctl monitors all)."
say "  3. Reload with 'hyprctl reload' or log out and back in."
