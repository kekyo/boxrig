#!/bin/sh
# boxrig - Under MIT. Run only on an idle ESP-WROVER-KIT. Resets its VT state.
set -eu
relay=$1
port=${2:?set PORT to the board UART}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# No relay or desktop core is running when the board receives the text.
exec 9<>"$port"
stty 2000000 raw -echo -hupcl -crtscts <&9
printf '\033c\033[7;14HABCDE\033[6n\033[16t\033[14t' >&9
printf '\033[7;19R\033[6;8;4t\033[4;240;320t' >"$tmp/expected"
timeout --foreground 5 dd bs=27 count=1 iflag=fullblock status=none <&9 >"$tmp/direct"
cmp "$tmp/expected" "$tmp/direct"
exec 9>&-

# A fresh relay sees only the query. The board must remember row 7, column 19.
printf '\033[6n' >"$tmp/query"
printf '\033[7;19R' >"$tmp/cursor"
timeout --foreground 5 "$relay" "$port" --record "$tmp/sent" --replies "$tmp/received" \
    -- sh -ec 'cat "$1/query"; dd bs=7 count=1 iflag=fullblock status=none of="$1/app"' _ "$tmp"
cmp "$tmp/query" "$tmp/sent"
cmp "$tmp/cursor" "$tmp/received"
cmp "$tmp/cursor" "$tmp/app"
printf '\033c' >"$port"
echo "PASS direct ESP32 cursor and pixel geometry, preserved cursor through a fresh relay"
