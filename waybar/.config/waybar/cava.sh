#!/usr/bin/env bash
bar="▁▂▃▄▅▆▇█"
dict="s/;//g;"
for ((i=0; i<${#bar}; i++)); do
    dict="${dict}s/$i/${bar:$i:1}/g;"
done

config_file="/tmp/waybar_cava_config"
cat > "$config_file" <<EOF
[general]
bars = 12
framerate = 30
autosens = 1

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
EOF

pkill -f "cava -p $config_file"
cava -p "$config_file" | sed -u "$dict"
