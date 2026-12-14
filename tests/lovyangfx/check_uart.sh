#!/bin/sh
# boxrig - Under MIT. Run only on an idle ESP-WROVER-KIT. Resets its VT state.
set -eu
relay=$1
port=${2:?set PORT to the board UART}
shift 2
flow=-crtscts
if [ "${1-}" = --rtscts ]; then flow=crtscts; fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# No relay or desktop core is running when the board receives the text.
exec 9<>"$port"
stty 2000000 raw -echo -hupcl "$flow" <&9
printf '\033c\033[7;14HABCDE\033[6n\033[16t\033[14t' >&9
printf '\033[7;19R\033[6;8;4t\033[4;240;320t' >"$tmp/expected"
timeout --foreground 5 dd bs=27 count=1 iflag=fullblock status=none <&9 >"$tmp/direct"
cmp "$tmp/expected" "$tmp/direct"
exec 9>&-

# A fresh relay sees only the query. The board must remember row 7, column 19.
printf '\033[6n' >"$tmp/query"
printf '\033[7;19R' >"$tmp/cursor"
timeout --foreground 5 "$relay" "$port" "$@" --record "$tmp/sent" --replies "$tmp/received" \
    -- sh -ec 'cat "$1/query"; dd bs=7 count=1 iflag=fullblock status=none of="$1/app"' _ "$tmp"
cmp "$tmp/query" "$tmp/sent"
cmp "$tmp/cursor" "$tmp/received"
cmp "$tmp/cursor" "$tmp/app"
echo "PASS direct ESP32 cursor and pixel geometry, preserved cursor through a fresh relay"

if [ "$flow" = crtscts ]; then
    # Generate a burst larger than the board's receive buffer. Vary the
    # requested positions so a missing or repeated reply fails comparison.
    i=0
    while [ "$i" -lt 8192 ]; do
        row=$((i % 30 + 1))
        col=$((i / 30 % 30 + 1))
        printf '\033[%d;%dH%040d\033[6n' "$row" "$col" "$i"
        printf '\033[%d;%dR' "$row" "$((col + 40))" >&3
        i=$((i + 1))
    done >"$tmp/burst" 3>"$tmp/expected"
    timeout --foreground 60 "$relay" "$port" --rtscts -- sh -ec '
        cat "$1/burst" &
        writer=$!
        dd iflag=fullblock bs="$2" count=1 status=none of="$1/app"
        wait "$writer"
    ' _ "$tmp" "$(wc -c <"$tmp/expected")"
    cmp "$tmp/expected" "$tmp/app"
    echo "PASS 8192 cursor reports during continuous RTS/CTS transfer"
fi
printf '\033c' >"$port"
