#!/bin/bash

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
mkdir -p "$CACHE_DIR" || exit 0
STATE="$CACHE_DIR/caffeinate.state"
PID=""
START=""
if [ -f "$STATE" ]; then
  { IFS= read -r PID; IFS= read -r START; } < "$STATE"
fi
ACTIVE=false
if [[ "$PID" =~ ^[0-9]+$ ]] && [ -n "$START" ] && \
   [ "$(ps -p "$PID" -o comm= 2>/dev/null)" = /usr/bin/caffeinate ] && \
   [ "$(ps -p "$PID" -o lstart= 2>/dev/null)" = "$START" ]; then
  ACTIVE=true
fi

if [ -n "$BUTTON" ]; then
  if [ "$ACTIVE" = true ]; then
    kill "$PID" 2>/dev/null
    rm -f "$STATE"
    ACTIVE=false
  else
    /usr/bin/caffeinate -id >/dev/null 2>&1 &
    PID=$!
    START=$(ps -p "$PID" -o lstart= 2>/dev/null)
    (umask 077; printf '%s\n%s\n' "$PID" "$START" > "$STATE")
    ACTIVE=true
  fi
fi
if [ "$ACTIVE" = true ]; then
  sketchybar --set "$NAME" icon=
else
  sketchybar --set "$NAME" icon=
fi
