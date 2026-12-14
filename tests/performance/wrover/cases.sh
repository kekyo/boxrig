#!/usr/bin/env bash
# Generate controls and take self-contained prefixes from individual demo runs.
# Usage: cases.sh OUTPUT [DIRECTORY-CONTAINING-grid.raw-view.raw-etc]
set -euo pipefail
out=$1
mkdir -p "$out"
for name in ascii colors cursor distant full rules sparse; do
    {
        for i in 0 1 2; do
            printf '\033[?2026h\033[?25l\033[H'
            case "$name" in
                ascii) text='Hello World!'; if ((i%2)); then text='hello world!'; fi
                    for ((j=0;j<200;j++)); do printf %s "$text"; done;;
                colors) for ((j=0;j<2400;j++)); do printf '\033[38;2;%d;200;170mA' "$(((j+i)%256))"; done;;
                cursor) for ((j=0;j<1000;j++)); do printf '\033[%d;%dH' "$((j%30+1))" "$((j%80+1))"; done;;
                full) printf '\033[%dm%2400s' "$((41+i%2))" '';;
                rules) text='⠟╬▀▄'; if ((i%2)); then text='⡷┬▄▀'; fi
                    for ((j=0;j<600;j++)); do printf %s "$text"; done;;
                sparse|distant)
                    text=B; if ((i%2)); then text=A; fi
                    width=2; if [[ $name == distant ]]; then width=6; fi
                    for ((row=1;row<=30;row++)); do
                        printf '\033[%d;1H' "$row"
                        for ((j=0;j<80/width;j++)); do printf '%-*s' "$width" "$text"; done
                    done;;
            esac
            printf '\033[?2026l'
        done
        printf '\033[6n'
    } >"$out/$name"
done
if (( $# == 2 )); then
    for name in grid view qrcode box dragon; do
        case "$name" in
            grid|view) count=3;;
            qrcode) count=10;;
            box) count=5;;
            dragon) count=1;;
        esac
        file=$2/$name.raw
        end=$(LC_ALL=C grep -aobF $'\033[?2026l' "$file" | sed -n "${count}p")
        test -n "$end"
        head -c "$(( ${end%%:*} + 8 ))" "$file" >"$out/$name"
    done
fi
sha256sum "$out"/*
