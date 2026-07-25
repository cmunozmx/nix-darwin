#!/bin/sh

# Shows the current network connection. Modern macOS removed the `airport`
# tool, so we resolve the interface backing the default route, map it to its
# hardware-port type, and show the Wi-Fi SSID when available (else the port
# name). Colors come from the shared palette. $CONFIG_DIR is set by sketchybar.
. "$CONFIG_DIR/colors.sh" 2>/dev/null

# Interface backing the default route (empty when fully offline).
IFACE=$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')

if [ -z "$IFACE" ]; then
  sketchybar --set "$NAME" icon="􀙈" label="Offline" \
    icon.color="${RED:-$WHITE}" label.color="${RED:-$WHITE}"
  exit 0
fi

# Map the interface (e.g. en0) to its hardware port (e.g. Wi-Fi).
PORT=$(networksetup -listallhardwareports 2>/dev/null | awk -v dev="$IFACE" '
  /^Hardware Port:/ { port = substr($0, 16) }
  $0 == "Device: " dev { print port; exit }')

case "$PORT" in
  *Wi-Fi*|*AirPort*)
    # ipconfig replaces the removed airport SSID lookup; may be blank if the
    # SSID is withheld (Location Services), so fall back to a generic label.
    SSID=$(ipconfig getsummary "$IFACE" 2>/dev/null | awk -F ' SSID : ' '/ SSID : / {print $2; exit}')
    [ -z "$SSID" ] && SSID="Wi-Fi"
    sketchybar --set "$NAME" icon="􀙇" label="$SSID" \
      icon.color="${ACCENT_COLOR:-$WHITE}" label.color="$WHITE"
    ;;
  *)
    # Ethernet / Thunderbolt bridge / USB LAN / VPN, etc.
    sketchybar --set "$NAME" icon="􀤆" label="${PORT:-Ethernet}" \
      icon.color="${ACCENT_COLOR:-$WHITE}" label.color="$WHITE"
    ;;
esac
