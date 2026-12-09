#!/bin/bash

runtime_dir="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR must be set}/paraelio-shell"
umask 077
mkdir -p -- "$runtime_dir"
chmod 700 -- "$runtime_dir"

geom=$(slurp | tr -d '\r')

if [ -n "$geom" ]; then
    echo "Geometry selected: $geom"

    # grim accepts the raw format (966,160 618x826)
    tmpfile="$runtime_dir/capture_$(date +%s%N).png"

    if grim -g "$geom" -t png "$tmpfile"; then
        # wf-recorder requires (618x826+966+160); sed converts the format.
        formatted_geom=$(printf '%s' "$geom" | sed -E 's/([0-9]+),([0-9]+) ([0-9]+)x([0-9]+)/\3x\4+\1+\2/')
        printf '%s\n' "$formatted_geom" > "$runtime_dir/geometry"

        printf '%s\n' "$tmpfile" > "$runtime_dir/image_path"
        sleep 0.1

        if [ "$1" == "screenshot" ]; then
            quickshell -c paraelio-shell ipc call capture open_screenshot
        else
            quickshell -c paraelio-shell ipc call capture open_record
        fi
    else
        echo "Grim failed."
    fi
fi
