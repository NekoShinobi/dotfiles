#!/bin/bash

# Build once at bar startup; interaction handlers never run a compiler.
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
SOURCE="$CONFIG_DIR/helpers/volume.c"
HELPER="$CACHE/volume"
[ ! -x "$HELPER" ] || [ "$SOURCE" -nt "$HELPER" ] || exit 0
command -v clang >/dev/null || exit 0
mkdir -p "$CACHE" || exit 0
TMP=$(mktemp "$CACHE/volume.XXXXXX") || exit 0
trap 'rm -f "$TMP"' EXIT
if clang -O2 -Wall -Wextra -framework CoreAudio "$SOURCE" -o "$TMP"; then
  chmod 755 "$TMP"
  mv -f "$TMP" "$HELPER"
fi
