#!/usr/bin/env bash
# Load each sample once over USB. Only the on-board replay is timed.
# Pipe this table through awk -f tests/performance/wrover/report.awk.
set -euo pipefail
port=$1
shift
exec 9<>"$port"
stty 2000000 raw -echo -hupcl -crtscts <&9
echo "case mode bytes input replies us feeds parse sync draws rows cells changed sent spans solid half raster wait push draw internal_free external_free"
for file; do
    size=$(wc -c <"$file")
    ((size > 0 && size <= 524288))
    printf '%08d' "$size" >&9
    cat "$file" >&9
    count=0
    expected=0
    while IFS= read -r -t 20 line <&9; do
        line=${line%$'\r'}
        case $line in
            RUN\ *)
                if ((count == 0)); then
                    case $line in
                        "RUN plain "*) expected=6;;
                        "RUN off "*) expected=12;;
                        *) exit 1;;
                    esac
                fi
                echo "${file##*/} ${line#RUN }"
                count=$((count+1));;
            DONE) ((expected && count == expected)); expected=0; break;;
            *ERROR*) echo "$line" >&2; exit 1;;
        esac
    done
    ((count && expected == 0))
done
