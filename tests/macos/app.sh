#!/bin/bash
# Exercise the shipped app with its real event loop, PTY and host policy.
set -eu
app=$1
emitter=$2
graphics=$3
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"$app" -- /bin/zsh -f -c '[[ -t 0 && -t 1 && $TERM == xterm-256color ]] && stty size > "$1"' test "$tmp/size"
grep -E '^[1-9][0-9]* [1-9][0-9]*$' "$tmp/size"
"$app" -- "$emitter" -t kitty-image-static --no-hold
BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1 "$app" -- "$emitter" -t kitty-image-external --no-hold
for mode in allow deny; do
    BOXRIG_ALLOW_GRAPHICS_EXTERNAL=$([[ $mode == allow ]] && echo 1 || echo 0) \
        "$app" -- "$graphics" "$tmp/report" "$mode" --once
    grep -qx 'PASS all' "$tmp/report"
done
result=0
"$app" -- /bin/zsh -f -c 'exit 42' || result=$?
test "$result" = 42
echo 'PASS AppKit event loop, PTY, zsh, Kitty host policy and child exit status'
