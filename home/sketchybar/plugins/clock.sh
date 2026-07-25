#!/usr/bin/env bash
# Updates the clock item label. Runs on the item's update_freq.

sketchybar --set "$NAME" label="$(date '+%Y-%m-%d %H:%M')"
