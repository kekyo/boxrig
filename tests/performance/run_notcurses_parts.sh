#!/usr/bin/env bash
# Measure a complete demospec on the native X11 terminal, in playback order.
set -euo pipefail
if [[ $# != 5 || ! $4 =~ ^[a-oq-z]+$ ]]; then
    echo "usage: $0 X11-BOXRIG NOTCURSES-DEMO DATA-DIR DEMOSPEC NEW-OUTPUT-DIR" >&2
    exit 2
fi
terminal=$(realpath "$1")
demo=$(realpath "$2")
data=$(realpath "$3")
spec=$4
out=$(realpath -m "$5")
tools=$(realpath "${BOXRIG_PERFORMANCE_DIR:-build/tests/performance}")
mkdir "$out"
export LC_ALL=C.UTF-8 BOXRIG_AUTO_URLS=0 BOXRIG_TERM=xterm-256color
export GDK_SCALE=1 GDK_DPI_SCALE=1
printf '%s\n' "$spec" > "$out/demospec.txt"
"$demo" -V > "$out/version.txt"
sha256sum "$terminal" "$demo" "$tools/notcurses_parts.so" > "$out/binaries.sha256"
"$tools/annotation_gl_vendor" > "$out/gpu.txt"
fc-match monospace > "$out/font.txt"

# Export the PID before exec so the probe reads boxrig's process CPU clock.
timeout --foreground 300 bash -c 'export BOXRIG_PARTS_PID=$$; exec "$@"' _ \
    "$terminal" --renderer=opengl -- bash -ec '
    demo=$1 data=$2 spec=$3 out=$4 tools=$5
    exec 2>"$out/child.log"
    title=boxrig-notcurses-$BOXRIG_PARTS_PID
    printf "\033]2;%s\007" "$title"
    windows=$(timeout 15 xdotool search --sync --onlyvisible --name "^$title$")
    for window in $windows; do
        if xprop -id "$window" WM_NORMAL_HINTS | grep -q "resize increment"; then
            xdotool windowsize --usehints "$window" 118 45
            break
        fi
    done
    until [[ $(stty size) == "45 118" ]]; do
        (( SECONDS < 20 )) || exit 1
        sleep 0.05
    done
    "$tools/terminal_geometry" > "$out/geometry.json"
    LD_PRELOAD="$tools/notcurses_parts.so" "$demo" -p "$data" -c -d 0.03 "$spec" 3>"$out/samples.tsv"
    touch "$out/demo-ok"
' _ "$demo" "$data" "$spec" "$out" "$tools" > "$out/terminal.log" 2>&1
[[ -f "$out/demo-ok" ]]

# DFSG builds omit some stats resets altogether. Validate the count before
# assigning selectors, so a skipped demo cannot shift every following row.
awk -v spec="$spec" 'NF != 8 || $1 <= 0 || $3 <= 0 || $6 || $7 || $8 {bad=1}
    END {exit (bad || NR != length(spec))}' "$out/samples.tsv" || {
    echo "Incomplete demo run (see $out/samples.tsv). Check the demospec, build and data files." >&2
    exit 1
}
{
    printf "part\twall_ns\tboxrig_cpu_ns\tframes\traster_bytes\twriteout_ns\tfailed_renders\tfailed_writes\tinput_errors\n"
    awk -v spec="$spec" '{print substr(spec, NR, 1) "\t" $0}' "$out/samples.tsv"
} > "$out/parts.tsv"
