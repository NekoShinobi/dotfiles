#!/bin/bash

# Focus feedback must not wait for window enumeration or the background lock.
source "$CONFIG_DIR/colors.sh"
FOCUSED=${1:-${FOCUSED_WORKSPACE:-}}
if [ -z "$FOCUSED" ]; then
  FOCUSED=$(aerospace list-workspaces --focused 2>/dev/null) || exit 0
fi
[ -n "$FOCUSED" ] || exit 0
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
mkdir -p "$CACHE"
printf '%s\n' "$FOCUSED" > "$CACHE/focused_workspace"
sketchybar --set '/space\..*/' background.drawing=off \
  icon.color="$ACCENT_COLOR" label.color="$ACCENT_COLOR" \
  --set "space.$FOCUSED" drawing=on background.drawing=on \
  background.color="$ACCENT_COLOR" icon.color="$BACKGROUND" label.color="$BACKGROUND"
