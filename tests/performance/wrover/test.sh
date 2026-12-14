#!/bin/sh
# Check both sides of an adjacent synchronized pair and the exact replies.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf '\033[?2026h\033[?25lA\033[6n\033[?2026l\033[?2026hB\033[6n\033[?2026l' > "$tmp/input"
printf '\033[1;2R\033[1;3R' > "$tmp/expected"
"$1" "$tmp/input" "$tmp/replies" > "$tmp/frames"
cmp "$tmp/expected" "$tmp/replies"
test "$(wc -c < "$tmp/frames")" = 307200
head -c 153600 "$tmp/frames" > "$tmp/first"
tail -c 153600 "$tmp/frames" > "$tmp/last"
if cmp -s "$tmp/first" "$tmp/last"; then exit 1; fi
