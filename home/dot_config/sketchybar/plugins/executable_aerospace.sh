#!/bin/bash

# Hover styling only; workspace_refresh owns discovery, labels and display placement.
source "$CONFIG_DIR/colors.sh"
FOCUSED=$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/focused_workspace" 2>/dev/null)
if [ -z "$FOCUSED" ]; then
  FOCUSED=$(aerospace list-workspaces --focused 2>/dev/null) || exit 0
fi
[ "${NAME#space.}" != "$FOCUSED" ] || exit 0
case "$SENDER" in
  mouse.entered)
    sketchybar --set "$NAME" background.drawing=on background.color="$ACCENT_COLOR" \
      label.color="$BACKGROUND" icon.color="$BACKGROUND"
    ;;
  mouse.exited)
    sketchybar --set "$NAME" background.drawing=off \
      label.color="$ACCENT_COLOR" icon.color="$ACCENT_COLOR"
    ;;
esac
