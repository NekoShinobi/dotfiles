#!/bin/bash

if [ "$SENDER" = mouse.exited.global ]; then
  sketchybar --set "$NAME" popup.drawing=off
  exit 0
fi
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
HELPER="$CACHE/volume"
export SKETCHYBAR_VOLUME_LOCK="$CACHE/volume.lock"
STATE=""
if [ "$SENDER" = mouse.scrolled ]; then
  DELTA=${SCROLL_DELTA:-0}
  [[ "$DELTA" =~ ^-?[0-9]+$ ]] || exit 0
  [ "$DELTA" -ne 0 ] || exit 0
  if [ -x "$HELPER" ]; then
    STATE=$("$HELPER" adjust "$DELTA" 2>/dev/null)
  fi
  if [ -z "$STATE" ]; then
    STATE=$(osascript "$CONFIG_DIR/plugins/volume.applescript" "$DELTA" 2>/dev/null) || exit 0
  fi
else
  if [ -x "$HELPER" ]; then
    STATE=$("$HELPER" get 2>/dev/null)
  fi
  if [ -z "$STATE" ]; then
    STATE=$(osascript "$CONFIG_DIR/plugins/volume.applescript" 2>/dev/null) || exit 0
  fi
fi
read -r VOLUME MUTED <<< "$STATE"
if [ "$VOLUME" = -1 ] && command -v betterdisplaycli >/dev/null; then
  VOLUME=$(betterdisplaycli get -ddc -value -vcp=audioSpeakerVolume -displayWithMainStatus)
fi
if [ "$MUTED" = true ]; then
  sketchybar --set "$NAME" icon="􀊣" label="Muted"
  exit 0
fi
[[ "$VOLUME" =~ ^[0-9]+$ ]] || exit 0
case $VOLUME in
  [6-9][0-9] | 100) ICON="􀊩" ;;
  [3-5][0-9]) ICON="􀊥" ;;
  [1-9] | [1-2][0-9]) ICON="􀊡" ;;
  *) ICON="􀊣" ;;
esac
sketchybar --set "$NAME" icon="$ICON" label="$VOLUME%"
