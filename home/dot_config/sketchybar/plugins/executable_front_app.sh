#!/bin/bash

case "$SENDER" in
  mouse.exited.global)
    exec "$CONFIG_DIR/plugins/sketchymenu/app_menu.sh" close
    ;;
  front_app_switched)
    APP=$INFO
    "$CONFIG_DIR/plugins/sketchymenu/app_menu.sh" close
    ;;
  *)
    # Routine/forced updates also initialize the label after a bar reload.
    APP=$(osascript -e 'tell application "System Events" to name of first application process whose frontmost is true' 2>/dev/null) || exit 0
    ;;
esac
[ -n "$APP" ] || exit 0
sketchybar --set "$NAME" label="$APP" icon="$("$CONFIG_DIR/plugins/icon_map_fn.sh" "$APP")"
