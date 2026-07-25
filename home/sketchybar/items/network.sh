#!/bin/bash

sketchybar --add item network right \
           --set network update_freq=30 \
                         script="$PLUGIN_DIR/network.sh" \
                         click_script="$PLUGIN_DIR/network_click.sh" \
           --subscribe network wifi_change system_woke
