#!/bin/bash
# Keep the middle square hidden until the batch is replaced by the right one.
# Then disconnect without releasing a second batch. The left square must return.
set -euo pipefail
host=${1:?set HOST to the display address}
exec 9<>"/dev/tcp/$host/8023"

show_square() {
    {
        printf '\033[2J'
        for row in {12..18}; do
            printf '\033[%d;%dH██████████' "$row" "$1"
        done
        printf '\033[6n'
    } >&9
    # The board processes queries even before a synchronized update is visible.
    IFS= read -r -t 5 -d R reply <&9
    [[ "$reply" == $'\033[18;'"$(($1 + 10))" ]]
}

case "${2:?prepare or exercise}" in
    prepare)
        printf '\033c\033[?25l\033[38;2;255;255;255;48;2;0;0;0m' >&9
        show_square 16 ;;
    exercise)
        printf '\033[?2026h' >&9
        show_square 36
        sleep 0.5
        show_square 56
        printf '\033[?2026l' >&9
        sleep 0.5
        printf '\033[?2026h' >&9
        show_square 16 ;;
    *) exit 2 ;;
esac
