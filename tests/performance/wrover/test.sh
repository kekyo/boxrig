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

# Timed and detailed replays must observe the same frames and replies.
"$1" "$tmp/input" "$tmp/all" --paired > "$tmp/pixels" 2>"$tmp/samples"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    cat "$tmp/frames" >> "$tmp/all-frames"
    cat "$tmp/expected" >> "$tmp/all-replies"
done
cmp "$tmp/all-frames" "$tmp/pixels"
cmp "$tmp/all-replies" "$tmp/all"
awk '$1 != "RUN" || $2 != (NR%4==1 || NR%4==0 ? "off" : "on") {exit 1}
     $2=="off" && ($10 || $13 || $15) {exit 1}
     $2=="on" && ($10!=2 || !$13 || !$15) {exit 1}
     END {if(NR!=12) exit 1}' "$tmp/samples"
sed 's/^RUN /pair /' "$tmp/samples" > "$tmp/table"
awk -f tests/performance/wrover/report.awk "$tmp/table" > "$tmp/result"
grep -q '^pair ' "$tmp/result"
# Missing runs and divergent replies are invalid even after warm-up.
head -n 11 "$tmp/table" > "$tmp/short"
if awk -f tests/performance/wrover/report.awk "$tmp/short" >/dev/null 2>&1; then exit 1; fi
awk 'NR==10 {$5="deadbeef"} {print}' "$tmp/table" > "$tmp/wrong"
if awk -f tests/performance/wrover/report.awk "$tmp/wrong" >/dev/null 2>&1; then exit 1; fi
# Ignore both warm-ups. Pair differences before sorting the two distributions.
awk 'BEGIN {split("9999 9999 201 200 100 120 303 300 400 402 504 500", t)}
     {$6=t[NR]; print}' "$tmp/table" > "$tmp/times"
awk -f tests/performance/wrover/report.awk "$tmp/times" | grep -qx 'pair off 300 100 500 303 +3'
awk '$2=="off" {$2="plain"; print}' "$tmp/times" > "$tmp/plain"
awk -f tests/performance/wrover/report.awk "$tmp/plain" | grep -qx 'pair plain 300 100 500 - -'
