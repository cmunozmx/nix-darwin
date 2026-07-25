#!/usr/bin/env bash
# Updates the front_app item label with the focused application's name.

if [ "$SENDER" = "front_app_switched" ]; then
  sketchybar --set "$NAME" label="$INFO"
fi
