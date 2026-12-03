#!/bin/bash

# Right-position items are placed right-to-left: CPU, RAM, SWAP.
sketchybar --add item swap right \
  --set swap icon="$ICON_SWAP" label="—" padding_left=0 \
  --add item memory right \
  --set memory icon="$ICON_RAM" label="—" padding_left=0 update_freq=5 \
    script="$PLUGIN_DIR/memory.sh" \
  --subscribe memory system_woke
