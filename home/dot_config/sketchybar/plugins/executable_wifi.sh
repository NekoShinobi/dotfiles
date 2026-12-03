#!/bin/bash

INTERFACE=$(networksetup -listallhardwareports 2>/dev/null | awk '/Hardware Port: (Wi-Fi|AirPort)/ {getline; print $2; exit}')
if [ -n "$INTERFACE" ] && ifconfig "$INTERFACE" 2>/dev/null | grep -q 'status: active'; then
  sketchybar --set "$NAME" icon=󰖩 label="Wi-Fi connected"
else
  sketchybar --set "$NAME" icon=󰖪 label="Wi-Fi disconnected"
fi
