#!/bin/bash
# Capture only the Civ6 X11 window and resize width into 1024..1280 (default 1280).
# Screenshot ONLY checks that truly require visual inspection (UI layout, icons, modals, rendering).
# Usage:
#   tools/devbox_shot.sh <output.png> [--width 1280] [--geom WxH+X+Y]
#   tools/devbox_shot.sh <output.png> --from-image <src.png> [--crop X,Y,W,H] [--width 1280]
# Also safe to source for a reusable shot <output.png> [args...] helper.

_devbox_shot_run() {
    local out="" width=1280 geom="" from_image="" crop=""
    local window_name="${CIV6_WINDOW_NAME:-Civilization VI}"
    local min_w=1024 max_w=1280

    while [ $# -gt 0 ]; do
        case "$1" in
            --width) width="$2"; shift 2 ;;
            --geom) geom="$2"; shift 2 ;;
            --from-image) from_image="$2"; shift 2 ;;
            --crop) crop="$2"; shift 2 ;;
            --window-name) window_name="$2"; shift 2 ;;
            -h|--help)
                sed -n '2,7p' "${BASH_SOURCE[0]}"
                return 0
                ;;
            -*)
                echo "devbox_shot: unknown option: $1" >&2
                return 2
                ;;
            *)
                if [ -z "$out" ]; then out="$1"; shift
                else echo "devbox_shot: unexpected argument: $1" >&2; return 2; fi
                ;;
        esac
    done

    if [ -z "$out" ]; then
        echo "devbox_shot: output path required" >&2
        return 2
    fi
    if ! [[ "$width" =~ ^[0-9]+$ ]] || [ "$width" -lt "$min_w" ] || [ "$width" -gt "$max_w" ]; then
        echo "devbox_shot: width must be an integer in ${min_w}..${max_w} (got: $width)" >&2
        return 2
    fi

    mkdir -p "$(dirname "$out")" || return 1

    if [ -n "${RT_DRY:-}" ] && [ -z "$from_image" ]; then
        scrot -o "$out" 2>/dev/null
        return $?
    fi

    if [ -n "$from_image" ]; then
        python3 - "$from_image" "$out" "$width" "$crop" <<'PY'
import sys
from PIL import Image

src, dst, target_w_s, crop_s = sys.argv[1:5]
target_w = int(target_w_s)
im = Image.open(src)
if crop_s:
    x, y, w, h = [int(v) for v in crop_s.split(",")]
    if w <= 0 or h <= 0:
        sys.exit(f"devbox_shot: invalid crop {crop_s}")
    im = im.crop((x, y, x + w, y + h))
orig_w, orig_h = im.size
if orig_w != target_w:
    target_h = max(1, round(orig_h * target_w / orig_w))
    im = im.resize((target_w, target_h), Image.Resampling.LANCZOS)
im.save(dst)
print(f"{dst} ({im.size[0]}x{im.size[1]}, from {orig_w}x{orig_h})")
PY
        return $?
    fi

    export DISPLAY="${DISPLAY:-:0}"
    export XAUTHORITY="${XAUTHORITY:-/run/user/1000/gdm/Xauthority}"

    local x="" y="" w="" h=""
    if [ -n "$geom" ]; then
        if [[ "$geom" =~ ^([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)$ ]]; then
            w="${BASH_REMATCH[1]}"; h="${BASH_REMATCH[2]}"
            x="${BASH_REMATCH[3]}"; y="${BASH_REMATCH[4]}"
        else
            echo "devbox_shot: --geom must match WxH+X+Y (got: $geom)" >&2
            return 2
        fi
    elif command -v xdotool >/dev/null 2>&1; then
        local g
        g=$(xdotool search --onlyvisible --name "$window_name" getwindowgeometry --shell 2>/dev/null | head -n 6 || true)
        if [ -n "$g" ]; then
            x=$(awk -F= '/^X=/ {print $2; exit}' <<<"$g")
            y=$(awk -F= '/^Y=/ {print $2; exit}' <<<"$g")
            w=$(awk -F= '/^WIDTH=/ {print $2; exit}' <<<"$g")
            h=$(awk -F= '/^HEIGHT=/ {print $2; exit}' <<<"$g")
        fi
    fi

    if [ -z "$w" ] && command -v xwininfo >/dev/null 2>&1; then
        local info
        info=$(xwininfo -name "$window_name" 2>/dev/null || true)
        if [ -n "$info" ]; then
            x=$(awk '/Absolute upper-left X:/ {print $4; exit}' <<<"$info")
            y=$(awk '/Absolute upper-left Y:/ {print $4; exit}' <<<"$info")
            w=$(awk '/Width:/ {print $2; exit}' <<<"$info")
            h=$(awk '/Height:/ {print $2; exit}' <<<"$info")
        fi
    fi

    if [ -z "$w" ] || [ -z "$h" ] || [ "$w" -le 0 ] || [ "$h" -le 0 ]; then
        echo "devbox_shot: window '$window_name' not found; refusing full-desktop capture" >&2
        return 1
    fi

    local raw_tmp
    raw_tmp=$(mktemp --suffix=.png) || return 1
    trap 'rm -f "$raw_tmp"' RETURN

    if ! scrot -z -o -a "${x},${y},${w},${h}" "$raw_tmp" 2>/dev/null; then
        echo "devbox_shot: scrot failed for region ${x},${y},${w},${h}" >&2
        return 1
    fi

    python3 - "$raw_tmp" "$out" "$width" <<'PY'
import sys
from PIL import Image

src, dst, target_w_s = sys.argv[1:4]
target_w = int(target_w_s)
im = Image.open(src)
orig_w, orig_h = im.size
if orig_w != target_w:
    target_h = max(1, round(orig_h * target_w / orig_w))
    im = im.resize((target_w, target_h), Image.Resampling.LANCZOS)
im.save(dst)
print(f"{dst} ({im.size[0]}x{im.size[1]}, cropped {orig_w}x{orig_h})")
PY
}

shot() {
    _devbox_shot_run "$@"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    set -euo pipefail
    _devbox_shot_run "$@"
fi
