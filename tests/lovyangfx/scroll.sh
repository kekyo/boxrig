#!/bin/bash
# Run after BoxrigScroll has booted. Sleep only to hold each view for the camera.
set -euo pipefail
exec 9<>"${1:?set the demo serial port}"
stty 115200 raw -echo -hupcl -crtscts <&9

expect_line() {
    local line
    IFS= read -r -t 5 line <&9
    line=${line%$'\r'}
    printf '%s\n' "$line"
    if [[ $line != "$1" ]]; then
        printf 'Expected "%s"\n' "$1" >&2
        exit 1
    fi
}

press() {
    local key=$1 offset=$2 status=$3
    shift 3
    printf '%s' "$key" >&9
    for expected; do expect_line "$expected"; done
    expect_line "key=$key offset=$offset status=$status draw=0"
}

press l 0 0
press x 0 0
sleep 1
press h 10 0
sleep 1
press r 10 0
press c 10 0 'Copy:' '02' '03' '04'
sleep 1
press d 9 0
sleep 1
press e 9 0
press c 9 0 'Copy:' '02' '03' '04' '05'
sleep 1
press u 10 0
sleep 1
press x 10 0
sleep 1
press s 10 0
linear=('Copy:' '02   boxrig   local selection' 'Row 03   boxrig   local selection' 'Row 04')
press c 10 0 "${linear[@]}"
sleep 1
press l 0 0
# Exceed the eight-row limit. The prior selection must remain available.
press e 0 3
press c 0 0 "${linear[@]}"
sleep 1
press h 10 0
sleep 1
press x 10 0
sleep 1
press l 0 0
sleep 1
press r 0 0
press c 0 0 'Copy:' '12' '13' '14'
sleep 1
press x 0 0
sleep 1
echo "PASS scrollback, rectangular and linear copy, extension and capacity limit"
