#!/bin/sh

# Click handler for the network item. sketchybar sets $BUTTON in the click
# environment ("left" / "right" / "other").
#   left  → open System Settings ▸ Network
#   right → toggle Wi-Fi power (no sudo needed via networksetup)

if [ "$BUTTON" = "right" ]; then
  WIFI_DEV=$(networksetup -listallhardwareports 2>/dev/null | awk '/Wi-Fi/{getline; print $2; exit}')
  [ -z "$WIFI_DEV" ] && exit 0
  STATE=$(networksetup -getairportpower "$WIFI_DEV" 2>/dev/null | awk '{print $NF}')
  if [ "$STATE" = "On" ]; then
    networksetup -setairportpower "$WIFI_DEV" off
  else
    networksetup -setairportpower "$WIFI_DEV" on
  fi
  # wifi_change fires on power toggle and refreshes the item automatically.
else
  /usr/bin/open 'x-apple.systempreferences:com.apple.Network-Settings.extension'
fi
