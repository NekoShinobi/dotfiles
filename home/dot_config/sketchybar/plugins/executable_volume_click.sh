#!/bin/bash

source "$CONFIG_DIR/colors.sh"
if [ "$BUTTON" = "right" ] || [ "$MODIFIER" = "shift" ]; then
  command -v SwitchAudioSource >/dev/null || exit 0
  args=(--remove '/volume.device\..*/' --set "$NAME" popup.drawing=toggle)
  CURRENT=$(SwitchAudioSource -t output -c) || exit 0
  COUNTER=0
  while IFS= read -r device; do
    [ -n "$device" ] || continue
    COLOR=$GREY
    [ "$device" != "$CURRENT" ] || COLOR=$WHITE
    printf -v select_device '%q -t output -s %q' "$(command -v SwitchAudioSource)" "$device"
    printf -v close_popup 'sketchybar --set %q popup.drawing=off --trigger display_volume_change' "$NAME"
    args+=(--add item "volume.device.$COUNTER" "popup.$NAME"
      --set "volume.device.$COUNTER" label="$device" label.color="$COLOR"
      click_script="$select_device && $close_popup")
    COUNTER=$((COUNTER + 1))
  done < <(SwitchAudioSource -a -t output)
  sketchybar "${args[@]}"
else
  CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
  if [ -x "$CACHE/volume" ] && SKETCHYBAR_VOLUME_LOCK="$CACHE/volume.lock" "$CACHE/volume" toggle >/dev/null 2>&1; then
    sketchybar --set "$NAME" popup.drawing=off
    exec "$CONFIG_DIR/plugins/volume.sh"
  fi
  MUTED=$(osascript -e 'output muted of (get volume settings)') || exit 0
  if [ "$MUTED" = false ]; then
    osascript -e 'set volume output muted true'
  else
    osascript -e 'set volume output muted false'
  fi
  sketchybar --set "$NAME" popup.drawing=off
  "$CONFIG_DIR/plugins/volume.sh"
fi
