#!/bin/bash
# Keep each build's manifest with its own files until all names and hashes match.
set -euo pipefail
export LC_ALL=C
targets=$(./build_package.sh --list-targets | awk '{print "linux-" $1 "-" $2 "-" $3}')
targets+=$'\nwin32\narduino'
if [[ $1 == matrix ]]; then
    jq -Rsc 'split("\n") | map(select(length > 0))' <<< "$targets"
    exit 0
fi

prefix=boxrig-$GITHUB_REF_NAME
commit=$(git rev-parse --verify "$GITHUB_SHA^{commit}")
select_files() {
    case $1 in
        linux-*) files=("$prefix-$1.tar.gz") ;;
        win32) files=("$prefix-win32-amd64.zip" "$prefix-win32-i686.zip") ;;
        arduino) files=("$prefix-arduino.zip") ;;
        *) exit 2 ;;
    esac
}
manifest() {
    echo "$GITHUB_REF_NAME $commit"
    sha256sum "${files[@]}"
}
case $1 in
    record)
        select_files "$2"
        mkdir bundle
        for file in "${files[@]}"; do
            test -s "artifacts/$file"
            cp "artifacts/$file" bundle/
        done
        (cd bundle && manifest | tee manifest.txt) ;;
    verify)
        if [[ ${2:-} == arduino ]]; then targets=arduino; fi
        mapfile -t selected <<< "$targets"
        diff -u <(printf 'release-%s\n' "${selected[@]}" | sort) \
            <(find downloads -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)
        mkdir -p verified
        for target in "${selected[@]}"; do
            select_files "$target"
            (
                cd "downloads/release-$target"
                diff -u <(printf '%s\n' manifest.txt "${files[@]}" | sort) \
                    <(find . -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)
                manifest | diff -u manifest.txt -
                for file in "${files[@]}"; do
                    test -s "$file"
                    cp "$file" ../../verified/
                done
            )
        done
        count=12
        if [[ $targets == arduino ]]; then count=1; fi
        test "$(find verified -type f | wc -l)" = "$count" ;;
    *) exit 2 ;;
esac
