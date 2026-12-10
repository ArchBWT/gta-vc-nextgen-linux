#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat <<'EOF'
Usage: ./install.sh [--apply-patches] <path_to_game_dir> [path_to_shaders_dir]

Installs GTA Vice City Nextgen Edition Linux configs, IVTweaker, DXVK tuning,
and native vkBasalt post-processing preset into the specified game directory.

Options:
  --apply-patches   Also apply optional Uzi animation patches (patches/*.patch)
  -h, --help        Show this help message

Notes:
  - <path_to_shaders_dir> defaults to: $HOME/.local/share/vkBasalt/vcne-shaders
  - <path_to_shaders_dir> MUST NOT contain spaces (vkBasalt strips spaces in paths).
EOF
}

APPLY_PATCHES=0
ARGS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --apply-patches)
            APPLY_PATCHES=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            ARGS+=("$1")
            shift
            ;;
    esac
done

if [[ ${#ARGS[@]} -lt 1 || ${#ARGS[@]} -gt 2 ]]; then
    usage >&2
    exit 1
fi

GAME_DIR="${ARGS[0]%/}"
SHADERS_DIR="${ARGS[1]:-$HOME/.local/share/vkBasalt/vcne-shaders}"
SHADERS_DIR="${SHADERS_DIR%/}"

if [[ ! -d "$GAME_DIR" ]]; then
    echo "Error: game directory does not exist: $GAME_DIR" >&2
    exit 1
fi

if [[ "$SHADERS_DIR" == *" "* ]]; then
    echo "Error: shaders directory path must NOT contain spaces (vkBasalt strips spaces):" >&2
    echo "  $SHADERS_DIR" >&2
    echo "Pass a space-free path as the second argument." >&2
    exit 1
fi

backup_once() {
    local target="$1"
    if [[ -f "$target" && ! -e "${target}.bak" ]]; then
        cp -p "$target" "${target}.bak"
        echo "Backed up: $target -> ${target}.bak"
    fi
}

disable_dll() {
    local target="$1"
    if [[ -f "$target" && ! -e "${target}.bak" ]]; then
        mv "$target" "${target}.bak"
        echo "Disabled conflicting binary: $target -> ${target}.bak"
    elif [[ -f "$target" && -e "${target}.bak" ]]; then
        echo "Warning: both $target and ${target}.bak exist; leaving untouched."
    fi
}

echo "==> Installing configs and IVTweaker into: $GAME_DIR"

mkdir -p "$GAME_DIR/pc" "$GAME_DIR/modloader"

for rel in commandline.txt dxvk.conf IVTweaker.ini pc/stream.ini; do
    backup_once "$GAME_DIR/$rel"
    cp "$SCRIPT_DIR/game/$rel" "$GAME_DIR/$rel"
done

backup_once "$GAME_DIR/IVTweaker.asi"
cp "$SCRIPT_DIR/game/IVTweaker.asi" "$GAME_DIR/IVTweaker.asi"

if [[ ! -f "$GAME_DIR/modloader/modloader.ini" ]]; then
    cp "$SCRIPT_DIR/game/modloader/modloader.ini" "$GAME_DIR/modloader/modloader.ini"
fi

echo "==> Disabling incompatible Windows ENB/D3D9 wrappers and ZolikaPatch (if present)"
for bin in d3d9.dll dax.dll dsound.dll ZolikaPatch.asi; do
    disable_dll "$GAME_DIR/$bin"
done

echo "==> Installing vkBasalt shaders to: $SHADERS_DIR"
mkdir -p "$SHADERS_DIR"
cp -a "$SCRIPT_DIR/vkBasalt_shaders/." "$SHADERS_DIR/"

backup_once "$GAME_DIR/vkBasalt.conf"
escaped_dir="${SHADERS_DIR//\\/\\\\}"
escaped_dir="${escaped_dir//&/\\&}"
escaped_dir="${escaped_dir//|/\\|}"
sed "s|{{SHADERS_DIR}}|$escaped_dir|g" "$SCRIPT_DIR/game/vkBasalt.conf.template" > "$GAME_DIR/vkBasalt.conf"
echo "Generated: $GAME_DIR/vkBasalt.conf"

if [[ $APPLY_PATCHES -eq 1 ]]; then
    if ! command -v patch >/dev/null 2>&1; then
        echo "Error: 'patch' command is required for --apply-patches" >&2
        exit 1
    fi
    echo "==> Applying optional patches"
    for p in "$SCRIPT_DIR/patches/"*.patch; do
        [[ -f "$p" ]] || continue
        echo "Applying $(basename "$p")..."
        patch -d "$GAME_DIR" -p1 --forward -N --backup --suffix=.pre_patch_bak < "$p" || true
    done
fi

echo ""
echo "Done! Add the following Launch Options in Steam (Properties -> Launch Options):"
echo "  ENABLE_VKBASALT=1 %command%"
echo ""
echo "Make sure both 64-bit and 32-bit vkBasalt packages are installed (e.g. vkbasalt + lib32-vkbasalt)."
