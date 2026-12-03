#!/bin/bash

# One controller discovers new workspaces and refreshes window icons in a batch.
sketchybar --add item aerospace_mode left \
  --set aerospace_mode icon="" icon.color="$ACCENT_COLOR" icon.padding_left=4 drawing=off \
  --add item workspace_focus left \
  --set workspace_focus drawing=off updates=on \
    script="$CONFIG_DIR/plugins/workspace_focus.sh" \
  --subscribe workspace_focus aerospace_workspace_change \
  --add item workspace_refresh left \
  --set workspace_refresh drawing=off updates=on update_freq=3 \
    script="$CONFIG_DIR/plugins/workspaces.sh" \
  --subscribe workspace_refresh aerospace_workspace_change aerospace_mode_change display_change system_woke space_windows_change

sketchybar --add item space_separator left \
  --set space_separator icon="|" icon.color="$ACCENT_COLOR" \
    icon.padding_left=4 icon.padding_right=7 label.drawing=off background.drawing=off
