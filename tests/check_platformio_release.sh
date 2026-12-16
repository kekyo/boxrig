#!/bin/bash
# Exercise the registry boundary without accessing a real account or publishing.
set -euo pipefail
script=$PWD/packaging/release/platformio.sh
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
cd "$root"
mkdir bin verified boxrig boxrig/src
export PATH="$root/bin:$PATH" GITHUB_REF_NAME=1.2.3 PLATFORMIO_AUTH_TOKEN=test-only
archive=verified/boxrig-$GITHUB_REF_NAME-arduino.zip
echo '{"name":"boxrig","version":"1.2.3"}' > boxrig/library.json
echo header > boxrig/src/boxrig.h
echo 'Not exported by PlatformIO' > boxrig/Kconfig
zip -qr "$archive" boxrig
ln -s /bin/true bin/sleep
cat > bin/curl <<'EOF'
#!/bin/bash
set -euo pipefail
[[ -z ${PLATFORMIO_AUTH_TOKEN:-} ]]
[[ ${!#} == https://api.registry.platformio.org/v3/packages/kekyo/library/boxrig ]]
case ${FAULT:-} in
    network) exit 28 ;;
    malformed) echo '{}'; exit ;;
    wrong_owner) echo '{"owner":{"username":"another"},"type":"library","name":"boxrig","versions":[{"name":"1.0.0"}]}'; exit ;;
esac
# Another version can be the latest even on a retry of a published tag.
versions='{"name":"2.0.0"}'
if [[ -d published && ${FAULT:-} != pending ]]; then
    if [[ -e pending ]]; then
        rm pending
    else
        versions+=',{"name":"1.2.3"}'
    fi
fi
echo '{"owner":{"username":"kekyo"},"type":"library","name":"boxrig","versions":['"$versions"']}'
EOF
cat > bin/pio <<'EOF'
#!/bin/bash
set -euo pipefail
[[ $1 == pkg ]]
if [[ $2 != publish ]]; then [[ -z ${PLATFORMIO_AUTH_TOKEN:-} ]]; fi
case $2 in
    pack)
        [[ $3 == --output ]]
        src=$(mktemp -d)
        unzip -q "$5" -d "$src"
        tar -czf "$4" -C "$src/boxrig" library.json src
        rm -rf "$src" ;;
    publish)
        echo publish >> writes
        [[ $PLATFORMIO_AUTH_TOKEN == test-only && ${FAULT:-} != auth ]]
        [[ $* == 'pkg publish --owner kekyo --type library --no-interactive verified/boxrig-1.2.3-arduino.zip' ]]
        mkdir published
        cp -r boxrig/library.json boxrig/src published/
        touch pending ;;
    install)
        [[ $* == 'pkg install --library kekyo/boxrig@1.2.3 --skip-dependencies --storage-dir '* ]]
        [[ ! -e pending && ${FAULT:-} != download ]]
        cp -r published "${!#}/boxrig"
        touch "${!#}/boxrig/.piopm" ;;
    *) exit 2 ;;
esac
EOF
chmod +x bin/curl bin/pio
expect_failure() {
    if bash "$script" > failure 2>&1; then
        echo "Unexpected publication success for $1" >&2
        exit 1
    fi
}

bash "$script"
test ! -e pending
bash "$script"
FAULT=download expect_failure 'failed download'
echo different > published/src/boxrig.h
expect_failure 'conflicting published file'
test "$(wc -l < writes)" = 1
echo 'PASS PlatformIO publishes once, waits for indexing and verifies existing content'

mv published previous
: > writes
PLATFORMIO_AUTH_TOKEN='' expect_failure 'missing secret'
grep -Fq PLATFORMIO_AUTH_TOKEN failure
FAULT=network expect_failure 'unavailable registry'
FAULT=malformed expect_failure 'invalid registry response'
FAULT=wrong_owner expect_failure 'unexpected registry owner'
cp "$archive" verified/boxrig-1.2.4-arduino.zip
GITHUB_REF_NAME=1.2.4 expect_failure 'mismatched version'
echo '{"name":"other","version":"1.2.3"}' > boxrig/library.json
zip -q "$archive" boxrig/library.json
expect_failure 'mismatched library name'
echo '{"name":"boxrig","version":"1.2.3"}' > boxrig/library.json
zip -q "$archive" boxrig/library.json
test ! -s writes
FAULT=auth expect_failure 'rejected token'
test "$(wc -l < writes)" = 1
echo 'PASS PlatformIO rejects invalid inputs and stops on registry or authentication errors'

: > writes
FAULT=pending expect_failure 'indexing timeout'
grep -Fq "kekyo/boxrig@$GITHUB_REF_NAME" failure
test "$(wc -l < writes)" = 1
echo 'PASS PlatformIO indexing timeout does not repeat the upload'
