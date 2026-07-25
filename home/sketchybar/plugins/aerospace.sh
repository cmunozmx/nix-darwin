#!/usr/bin/env bash
# Highlights this workspace item when it is the focused AeroSpace workspace.
#   $1              = this item's workspace id (passed in the script string)
#   FOCUSED_WORKSPACE = set by the aerospace_workspace_change trigger
# On first load (no event fired yet) fall back to querying AeroSpace directly.
# Full path: sketchybar runs under launchd with a minimal PATH.

AEROSPACE=/run/current-system/sw/bin/aerospace
FOCUSED="${FOCUSED_WORKSPACE:-$("$AEROSPACE" list-workspaces --focused)}"

if [ "$1" = "$FOCUSED" ]; then
  sketchybar --set "$NAME" background.drawing=on icon.color=0xff1e1e2e
else
  sketchybar --set "$NAME" background.drawing=off icon.color=0xffffffff
fi
