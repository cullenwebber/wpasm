#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="${BUILD_DIR:-$ROOT/build}"
OBJ_DIR="$BUILD_DIR/obj"
WP_OBJ_DIR="$BUILD_DIR/obj_wp"
mkdir -p "$OBJ_DIR" "$WP_OBJ_DIR"

NASM="${NASM:-nasm}"
if [[ -z "${LD:-}" ]]; then
    if command -v x86_64-elf-ld >/dev/null 2>&1; then
        LD="x86_64-elf-ld"
    else
        LD="ld"
    fi
fi

NASM_FLAGS=(-f elf64 -I "$ROOT/src/runtime/" -I "$ROOT/src/" -I "$ROOT/src/wp-admin/" -g -F dwarf)
if [[ -n "${NASM_EXTRA:-}" ]]; then read -r -a _extra <<< "$NASM_EXTRA"; NASM_FLAGS+=("${_extra[@]}"); fi
LD_FLAGS=(-static -nostdlib)

RUNTIME_MODULES=(
    sys arena buf str array regex crypto encode fmt date mysql http fcgi gettext hooks xml turbo gzip
)

assemble_runtime() {
    RUNTIME_OBJS=()
    for mod in "${RUNTIME_MODULES[@]}"; do
        local src="$ROOT/src/runtime/${mod}.asm"
        local obj="$OBJ_DIR/rt_${mod}.o"
        "$NASM" "${NASM_FLAGS[@]}" "$src" -o "$obj"
        RUNTIME_OBJS+=("$obj")
    done
}

assemble_wp() {
    WP_OBJS=()
    while IFS= read -r src; do
        local rel="${src#$ROOT/src/}"
        local flat="${rel//\//_}"
        local obj="$WP_OBJ_DIR/${flat%.asm}.o"
        "$NASM" "${NASM_FLAGS[@]}" "$src" -o "$obj"
        WP_OBJS+=("$obj")
    done < <(find "$ROOT/src" -name '*.asm' ! -path "$ROOT/src/runtime/*" ! -path "$ROOT/src/main.asm" | sort)
}

case "${1:-build}" in
    build)
        assemble_runtime
        assemble_wp
        "$NASM" "${NASM_FLAGS[@]}" "$ROOT/src/main.asm" -o "$OBJ_DIR/main.o"
        "$LD" "${LD_FLAGS[@]}" "${RUNTIME_OBJS[@]}" "${WP_OBJS[@]}" "$OBJ_DIR/main.o" -o "$BUILD_DIR/wp-fcgi"
        echo "Built $BUILD_DIR/wp-fcgi ($(wc -c < "$BUILD_DIR/wp-fcgi" | tr -d ' ') bytes, ${#RUNTIME_OBJS[@]} runtime + ${#WP_OBJS[@]} WP modules, zero libc)"
        ;;
    clean)
        rm -rf "$BUILD_DIR"
        echo "Cleaned $BUILD_DIR"
        ;;
    *)
        echo "Usage: $0 [build|clean]" >&2
        exit 1
        ;;
esac
