#!/usr/bin/env bash

START_CMD="wlsunset -s 22:00 -S 06:00 -d 60 -t 4200 -T 6500"

case "$1" in
    toggle)
        if pgrep -x wlsunset > /dev/null; then
            pkill -x wlsunset
        else
            $START_CMD >/dev/null 2>&1 &
        fi
        pkill -RTMIN+8 waybar
        ;;
    cycle)
        if pgrep -x wlsunset > /dev/null; then
            pkill -USR1 -x wlsunset
        fi
        ;;
    *)
        if pgrep -x wlsunset > /dev/null; then
            echo '{"text": "󰖔", "tooltip": "Luz nocturna activa (22:00 - 06:00)\nClic izq: Desactivar | Clic der: Forzar tono", "class": "active"}'
        else
            echo '{"text": "󰖙", "tooltip": "Luz nocturna desactivada\nClic izq: Activar", "class": "inactive"}'
        fi
        ;;
esac
