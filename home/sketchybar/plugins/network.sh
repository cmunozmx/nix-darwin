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
*Wi-Fi* | *AirPort*)
	SSID=$(networksetup -getairportnetwork "$IFACE" 2>/dev/null | sed 's/^Current Wi-Fi Network: //')
	# If not associated, networksetup returns the full "You are not associated…" string
	case "$SSID" in
	You\ are\ not*) SSID="Wi-Fi" ;;
	esac

	# Signal strength → icon color tier. RSSI is only exposed by
	# system_profiler on modern macOS (slow ~6s, but sketchybar runs scripts
	# asynchronously so it never blocks the bar).
	RSSI=$(system_profiler SPAirPortDataType 2>/dev/null | awk -F': ' '/Signal \/ Noise/ {split($2, a, " "); print a[1]; exit}')
	case "$RSSI" in
	-[0-9]* | [0-9]*) ;;      # numeric dBm, keep it
	*) RSSI="" ;;             # missing / garbage
	esac
	if [ -z "$RSSI" ]; then
		COLOR="${ACCENT_COLOR:-$WHITE}"   # unknown strength
	elif [ "$RSSI" -ge -60 ]; then
		COLOR="${GREEN:-$WHITE}"          # strong
	elif [ "$RSSI" -ge -75 ]; then
		COLOR="${YELLOW:-$WHITE}"         # medium
	else
		COLOR="${RED:-$WHITE}"            # weak
	fi
	sketchybar --set "$NAME" icon="􀙇" icon.color="$COLOR" label="$SSID" label.color="$WHITE"
	;;
*)
	# Ethernet / Thunderbolt bridge / USB LAN / VPN, etc.
	sketchybar --set "$NAME" icon="􀤆" label="${PORT:-Ethernet}" \
		icon.color="${ACCENT_COLOR:-$WHITE}" label.color="$WHITE"
	;;
esac
