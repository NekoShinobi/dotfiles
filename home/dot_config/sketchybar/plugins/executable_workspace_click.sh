#!/bin/bash

aerospace workspace "$1" || exit 0
exec "$CONFIG_DIR/plugins/workspace_focus.sh" "$1"
