#!/bin/bash
# Publish the same verified source ZIP used for GitHub Releases and Arduino.
set -euo pipefail
tag=$GITHUB_REF_NAME
spec=kekyo/boxrig@$tag
archive=verified/boxrig-$tag-arduino.zip
publish_token=${PLATFORMIO_AUTH_TOKEN:-}
unset PLATFORMIO_AUTH_TOKEN
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export PLATFORMIO_CORE_DIR="$work/core"

# PlatformIO applies the library.json export rules when repacking a ZIP.
pio pkg pack --output "$work/package.tar.gz" "$archive"
mkdir "$work/expected" "$work/installed"
tar -xzf "$work/package.tar.gz" -C "$work/expected"
jq -e --arg tag "$tag" '.name == "boxrig" and .version == $tag' \
    "$work/expected/library.json" >/dev/null ||
    { echo "Expected $spec in the verified package" >&2; exit 1; }

# Only a successful lookup of the existing library can establish that a version
# is missing. Never treat an API or authentication error as permission to upload.
# https://api.registry.platformio.org/v3/openapi.yaml
lookup() {
    curl --fail --silent --show-error --max-time 20 \
        https://api.registry.platformio.org/v3/packages/kekyo/library/boxrig |
        jq -er --arg tag "$tag" '
            if .type != "library" or .owner.username != "kekyo" or .name != "boxrig"
                or (.versions | type != "array" or length == 0 or
                    any(.[]; .name | type != "string" or length == 0))
            then error("Unexpected PlatformIO response for kekyo/boxrig")
            elif any(.versions[]; .name == $tag) then "published"
            else "missing" end'
}

state=$(lookup)
if [[ $state == missing ]]; then
    [[ -n $publish_token ]] || { echo 'Missing PLATFORMIO_AUTH_TOKEN' >&2; exit 1; }
    PLATFORMIO_AUTH_TOKEN="$publish_token" pio pkg publish \
        --owner kekyo --type library --no-interactive "$archive"

    # Publication is asynchronous. Retry only the public lookup, never the upload.
    for attempt in {1..30}; do
        echo "Waiting for PlatformIO to index $spec ($attempt/30)"
        sleep 10
        state=$(lookup)
        [[ $state == published ]] && break
    done
    [[ $state == published ]] || { echo "Timed out waiting for $spec" >&2; exit 1; }
else
    echo "Already published, checking $spec"
fi

# Install the exact version from the public registry. Only the package manager's
# local installation metadata is absent from the original tarball.
pio pkg install --library "$spec" --skip-dependencies --storage-dir "$work/installed"
diff -qr --no-dereference --exclude=.piopm "$work/expected" "$work/installed/boxrig" ||
    { echo "PlatformIO contents differ for $spec" >&2; exit 1; }
echo "Verified $spec in the PlatformIO Registry"
