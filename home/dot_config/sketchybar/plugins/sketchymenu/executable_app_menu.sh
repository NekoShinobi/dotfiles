#!/bin/bash

# Use the existing JSON menu reader to preserve commas, quotes and real indices.
source "$CONFIG_DIR/colors.sh"
MENU_DIR="$CONFIG_DIR/plugins/sketchymenu"
CMD="${1:-toggle}"
MENU_PATH="${2:-}"
APP="${3:-}"

clear_menu() {
  sketchybar --remove '/menu\..*/' 2>/dev/null || true
}
close_menu() {
  sketchybar --set front_app popup.drawing=off
  clear_menu
}

if [ "$SENDER" = mouse.exited.global ] || [ "$CMD" = close ]; then
  close_menu
  exit 0
fi
if [ "$CMD" = toggle ]; then
  STATE=$(sketchybar --query front_app 2>/dev/null | jq -r '.popup.drawing')
  if [ "$STATE" = on ]; then
    close_menu
    exit 0
  fi
  CMD=load
  MENU_PATH=""
fi
[ "$CMD" != load_top ] || { CMD=load; MENU_PATH=""; }
[ "$CMD" != load_sub ] || CMD=load
if [ -n "$MENU_PATH" ] && ! [[ "$MENU_PATH" =~ ^[0-9]+(/[0-9]+)*$ ]]; then
  exit 1
fi
if [ -z "$APP" ]; then
  APP=$(osascript -e 'tell application "System Events" to name of first application process whose frontmost is true') || exit 1
fi

if [ "$CMD" = click ]; then
  osascript "$MENU_DIR/click_menu_item.applescript" "$APP" "$MENU_PATH" || exit 1
  close_menu
  exit 0
fi
[ "$CMD" = load ] || exit 1
MENUS=$(osascript -l JavaScript "$MENU_DIR/get_menu.js" "$APP") || { close_menu; exit 1; }
printf '%s' "$MENUS" | jq -e 'type == "array"' >/dev/null || { close_menu; exit 1; }
if [ -n "$MENU_PATH" ]; then
  ITEMS=$(printf '%s' "$MENUS" | jq -c --arg path "$MENU_PATH" '[.. | objects | select(.path? == $path) | .items[]?]')
else
  ITEMS=$MENUS
fi
clear_menu
args=(--set front_app popup.drawing=on)
if [ -n "$MENU_PATH" ]; then
  PARENT=""
  [[ "$MENU_PATH" != */* ]] || PARENT=${MENU_PATH%/*}
  printf -v back '%q load %q %q' "$0" "$PARENT" "$APP"
  args+=(--add item menu.back popup.front_app --set menu.back label="‹ Back"
    icon.drawing=off click_script="$back")
fi
INDEX=0
while IFS= read -r item; do
  label=$(printf '%s' "$item" | jq -r '.name')
  path=$(printf '%s' "$item" | jq -r '.path')
  enabled=$(printf '%s' "$item" | jq -r 'if .enabled == false then false else true end')
  separator=$(printf '%s' "$item" | jq -r '.separator // false')
  submenu=$(printf '%s' "$item" | jq -r '.type == "menu_bar_item" or .hasSubmenu == true')
  click=""
  color=$ACCENT_COLOR
  if [ "$separator" = true ]; then
    label="────────"
  elif [ "$enabled" = false ]; then
    color=$GREY
  elif [ "$submenu" = true ]; then
    label+=" ▸"
    printf -v click '%q load %q %q' "$0" "$path" "$APP"
  else
    printf -v click '%q click %q %q' "$0" "$path" "$APP"
  fi
  args+=(--add item "menu.item.$INDEX" popup.front_app
    --set "menu.item.$INDEX" label="$label" icon.drawing=off
    label.color="$color" background.color="$BACKGROUND"
    background.corner_radius=7 click_script="$click")
  INDEX=$((INDEX + 1))
done < <(printf '%s' "$ITEMS" | jq -c '.[]')
sketchybar "${args[@]}"
