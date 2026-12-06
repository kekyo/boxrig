#!/bin/sh
# Changing CPU targets in an existing SDK build must produce the same
# parser and decoder objects as a fresh build for the final target.
set -eu
make_command=$1
dir=$2
# The measured archive must use the selected core profile too.
compact=$dir/compact
"$make_command" BUILD_DIR="$compact" CPPFLAGS="-DBOXRIG_FEATURE_COMPACT_CELLS=1" \
    "$compact/text-measurement/libboxrig.a" "$compact/libboxrig.a"
${AR:-ar} t "$compact/libboxrig.a" > "$compact/expected.members"
${AR:-ar} t "$compact/text-measurement/libboxrig.a" > "$compact/actual.members"
cmp "$compact/expected.members" "$compact/actual.members"

cc=${CC:-cc}
case $($cc -dumpmachine) in
    i?86-*|x86_64-*) ;;
    *) exit 0 ;;
esac
build_objects() {
    path=$1
    "$make_command" BUILD_DIR="$path" CFLAGS="-O2 $2" \
        "$path/core/parser.o" "$path/core/graphics_base64.o" "$path/core/utf8proc.o"
}
build_objects "$dir/reused" "-mssse3"
for isa in sse2 no-sse2; do
    build_objects "$dir/reused" "-mno-ssse3 -m$isa"
    build_objects "$dir/fresh-$isa" "-mno-ssse3 -m$isa"
    for object in parser graphics_base64 utf8proc; do
        cmp "$dir/reused/core/$object.o" "$dir/fresh-$isa/core/$object.o"
    done
done
