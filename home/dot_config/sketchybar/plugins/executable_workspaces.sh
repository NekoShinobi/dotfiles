#!/bin/bash

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/plugins/icon_map_fn.sh" >/dev/null

# Callbacks can overlap the routine refresh. Do not build competing item lists.
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
mkdir -p "$CACHE_DIR" || exit 0
LOCK="$CACHE_DIR/workspaces.lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  owner=$(cat "$LOCK/pid" 2>/dev/null)
  [[ "$owner" =~ ^[0-9]+$ ]] || exit 0
  kill -0 "$owner" 2>/dev/null && exit 0
  rm -f "$LOCK/pid"
  rmdir "$LOCK" 2>/dev/null || exit 0
  mkdir "$LOCK" 2>/dev/null || exit 0
fi
printf '%s\n' "$$" > "$LOCK/pid"
trap 'rm -f "$LOCK/pid"; rmdir "$LOCK" 2>/dev/null' EXIT

WORKSPACES=$(aerospace list-workspaces --all --json --format '%{workspace}%{monitor-appkit-nsscreen-screens-id}' 2>/dev/null) || exit 0
WINDOWS=$(aerospace list-windows --all --json --format '%{workspace}%{app-name}' 2>/dev/null) || exit 0
FOCUSED=$(aerospace list-workspaces --focused 2>/dev/null) || exit 0
EXISTING=$(sketchybar --query bar) || exit 0
args=()
# One jq process joins snapshots and writes NUL-delimited fields. Avoid starting
# several jq processes per workspace, and preserve spaces/quotes in app names.
while IFS= read -r -d '' kind; do
  IFS= read -r -d '' sid || break
  if [ "$kind" = remove ]; then
    args+=(--remove "$sid")
    continue
  fi
  IFS= read -r -d '' monitor || break
  IFS= read -r -d '' exists || break
  IFS= read -r -d '' count || break
  icons=""
  for ((i=0; i<count; i++)); do
    IFS= read -r -d '' app || break
    icon_map "$app"
    icons+="$icon_result  "
  done
  [[ "$monitor" =~ ^[1-9][0-9]*$ ]] || continue
  name="space.$sid"
  if [ "$exists" = false ]; then
    printf -v click '%q %q' "$CONFIG_DIR/plugins/workspace_click.sh" "$sid"
    args+=(--add item "$name" left --move "$name" before space_separator
      --set "$name" icon="$sid" padding_right=0 label.padding_right=7
      icon.padding_left=7 icon.padding_right=4
      label.font=sketchybar-app-font:Regular:13.0
      background.corner_radius=7 background.height=19
      click_script="$click" script="$CONFIG_DIR/plugins/aerospace.sh"
      --subscribe "$name" mouse.entered mouse.exited)
  fi
  drawing=off
  [ -z "$icons" ] && [ "$sid" != "$FOCUSED" ] || drawing=on
  args+=(--set "$name" display="$monitor" drawing="$drawing" label="$icons")
done < <(jq -jn --argjson workspaces "$WORKSPACES" --argjson windows "$WINDOWS" --argjson existing "$EXISTING" '
  if ($workspaces | type) != "array" or ($windows | type) != "array" or ($existing.items | type) != "array" then
    empty
  else
    ($workspaces | map("space." + .workspace)) as $names |
    ($existing.items[] | select(startswith("space.")) | . as $item |
      select(($names | index($item)) == null) | "remove\u0000" + $item + "\u0000"),
    ($workspaces[] | . as $ws |
      [$windows[] | select(.workspace == $ws.workspace) | ."app-name"] | unique as $apps |
      "workspace\u0000" + $ws.workspace + "\u0000" + ($ws."monitor-appkit-nsscreen-screens-id" | tostring) + "\u0000" +
      (($existing.items | index("space." + $ws.workspace)) != null | tostring) + "\u0000" +
      ($apps | length | tostring) + "\u0000", ($apps[] + "\u0000"))
  end
' 2>/dev/null)

# A fallback for configs without an on-mode-changed callback.
MODE=$(aerospace list-modes --current 2>/dev/null) || MODE=main
if [ "$MODE" = main ]; then
  args+=(--set aerospace_mode drawing=off)
else
  args+=(--set aerospace_mode drawing=on)
fi
sketchybar "${args[@]}"
# An earlier snapshot must not override a workspace clicked while it was read.
# Query fresh focus here rather than inheriting the callback snapshot.
FOCUSED_WORKSPACE="" "$CONFIG_DIR/plugins/workspace_focus.sh"
