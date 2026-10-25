#!/bin/bash

geom=$(slurp | tr -d '\r')

if [ -n "$geom" ]; then
    echo "Geometry selected: $geom"
    
    # O grim aceita o formato bruto (966,160 618x826)
    tmpfile="/tmp/quickmuse_capture_$(date +%s%N).png"
    grim -g "$geom" -t png "$tmpfile"
    
    if [ $? -eq 0 ]; then
        # O wf-recorder exige o formato (618x826+966+160). O sed faz essa conversão.
        formatted_geom=$(echo "$geom" | sed -E 's/([0-9]+),([0-9]+) ([0-9]+)x([0-9]+)/\3x\4+\1+\2/')
        echo "$formatted_geom" > /tmp/quickmuse_geometry
        
        echo "$tmpfile" > /tmp/quickmuse_image_path
        sleep 0.1
        
        if [ "$1" == "screenshot" ]; then
            quickshell -c muse ipc call capture open_screenshot
        else
            quickshell -c muse ipc call capture open_record
        fi
    else
        echo "Grim failed."
    fi
fi
