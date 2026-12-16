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
    force|cycle)
        if pgrep -x wlsunset > /dev/null; then
            pkill -USR1 -x wlsunset
        else
            $START_CMD >/dev/null 2>&1 &
            for _ in 1 2 3 4 5 6 7 8 9 10; do
                pgrep -x wlsunset > /dev/null && break
                sleep 0.1
            done
            pkill -USR1 -x wlsunset
            sleep 0.1
            pkill -USR1 -x wlsunset
        fi
        pkill -RTMIN+8 waybar
        ;;
    *)
        if pgrep -x wlsunset > /dev/null; then
            echo '{"text": "󰖔", "tooltip": "Luz nocturna activa (22:00 - 06:00)\nClic izq: Desactivar | Clic der: Forzar tono", "class": "active"}'
        else
            echo '{"text": "󰖙", "tooltip": "Luz nocturna desactivada\nClic izq: Activar", "class": "inactive"}'
        fi
        ;;
esac
