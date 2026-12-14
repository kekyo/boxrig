#!/usr/bin/env bash
# Load each sample once over USB. Only the on-board replay is timed.
set -euo pipefail
port=$1
shift
exec 9<>"$port"
stty 2000000 raw -echo -hupcl -crtscts <&9
echo "case bytes input replies us feeds parse sync draws rows cells changed sent spans solid half raster wait push draw internal_free external_free"
for file; do
    size=$(wc -c <"$file")
    ((size > 0 && size <= 524288))
    printf '%08d' "$size" >&9
    cat "$file" >&9
    count=0
    while IFS= read -r -t 20 line <&9; do
        line=${line%$'\r'}
        case $line in
            RUN\ *) echo "${file##*/} ${line#RUN }"; count=$((count+1));;
            DONE) break;;
            *ERROR*) echo "$line" >&2; exit 1;;
        esac
    done
    ((count == 6))
done
