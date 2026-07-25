#!/bin/bash

sketchybar --add item network right \
           --set network update_freq=30 \
                         script="$PLUGIN_DIR/network.sh" \
                         click_script="/usr/bin/open 'x-apple.systempreferences:com.apple.Network-Settings.extension'" \
           --subscribe network wifi_change system_woke
