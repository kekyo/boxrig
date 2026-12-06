#!/bin/sh
set -eu

make_command=$1
build=$(mktemp -d "${TMPDIR:-/tmp}/boxrig-rule-dependencies.XXXXXX")
trap 'rm -rf "$build"' EXIT
export MAKEFLAGS= MFLAGS= MAKEOVERRIDES=

core=$build/core/utf8.o
server=$build/tests/fcitx4_server
emitter=$build/boxrig_emitter/posix/boxrig_emitter
"$make_command" --no-print-directory BUILD_DIR="$build" "$core" "$server" "$emitter"
"$make_command" --no-print-directory -q BUILD_DIR="$build" "$core" "$server" "$emitter"

# A test rule edit should rebuild the test driver and reuse the core object.
"$make_command" --no-print-directory -q -W tests/ime/fcitx.mk BUILD_DIR="$build" "$core"
status=0
"$make_command" --no-print-directory -q -W tests/ime/fcitx.mk BUILD_DIR="$build" "$server" || status=$?
if [ "$status" -ne 1 ]; then
    echo "Expected the Fcitx test driver to need rebuilding after its rule changed (make -q returned $status)." >&2
    exit 1
fi

# An example can change its build independently of libraries and test drivers.
"$make_command" --no-print-directory -q -W examples/boxrig_emitter/rules.mk BUILD_DIR="$build" "$core" "$server"
status=0
"$make_command" --no-print-directory -q -W examples/boxrig_emitter/rules.mk BUILD_DIR="$build" "$emitter" || status=$?
if [ "$status" -ne 1 ]; then
    echo "Expected the emitter example to need rebuilding after its rule changed (make -q returned $status)." >&2
    exit 1
fi

# A change to the core compilation rules has the opposite effect.
"$make_command" --no-print-directory -q -W src/core/rules.mk BUILD_DIR="$build" "$server"
status=0
"$make_command" --no-print-directory -q -W src/core/rules.mk BUILD_DIR="$build" "$core" || status=$?
if [ "$status" -ne 1 ]; then
    echo "Expected the core object to need rebuilding after its rule changed (make -q returned $status)." >&2
    exit 1
fi
