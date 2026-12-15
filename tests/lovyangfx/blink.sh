#!/bin/bash
# Display two blinking text regions and a blinking cursor on the idle VT.
# The peer closes before recording to exercise timeouts between connections.
set -euo pipefail
exec 9<>"/dev/tcp/${1:?set HOST to the display address}/8023"
{
    printf '\033c\033[?25l\033[?2026h\033[38;2;255;255;255;48;2;0;0;0m\033[2J'
    for row in {8..21}; do
        printf '\033[%d;11H\033[5m████████████████████\033[51G\033[6m████████████████████' "$row"
    done
    printf '\033[25m\033[15;41H\033]12;#ffffff\007\033[1 q\033[?25h\033[?2026l\033[6n'
} >&9
IFS= read -r -t 5 -d R reply <&9
[[ "$reply" == $'\033[15;41' ]]
