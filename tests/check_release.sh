#!/bin/bash
# Simulate tag events and release retries using local Git remotes only.
set -euo pipefail
scripts=$PWD/packaging/release
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
export GIT_ALLOW_PROTOCOL=file GIT_CONFIG_GLOBAL="$root/gitconfig" GIT_CONFIG_NOSYSTEM=1
export GITHUB_REPOSITORY=kekyo/boxrig GITHUB_EVENT_NAME=push GITHUB_EVENT_PATH="$root/event"
export GITHUB_OUTPUT="$root/outputs" PATH="$root/bin:$PATH"
export GITHUB_REF_NAME=1.0.0 GITHUB_REF_TYPE=tag
mkdir "$root/bin"
cat > "$root/bin/npx" <<'EOF'
#!/bin/bash
echo "${VERSION:-$GITHUB_REF_NAME}"
EOF
chmod +x "$root/bin/npx"
git config --global user.name Test
git config --global user.email test@example.org
git init -qb main "$root/source"
cp build_package.sh "$root/source/"
mkdir "$root/source/packaging"
cp packaging/common.sh "$root/source/packaging/"
cd "$root/source"
git add .
git commit -qm 'First version'
git tag "$GITHUB_REF_NAME"
git clone -q --bare . "$root/origin"
git remote add origin "$root/origin"
git fetch -q origin
export GITHUB_SHA
GITHUB_SHA=$(git rev-parse HEAD)
expect_failure() {
    if "$@" > "$root/failure" 2>&1; then
        echo "Unexpected success: $*" >&2
        exit 1
    fi
}
select_tag() {
    : > "$GITHUB_OUTPUT"
    bash "$scripts/source.sh" select
    grep -Fxq "eligible=$1" "$GITHUB_OUTPUT"
}
echo '{"created":true,"forced":false,"deleted":false}' > "$GITHUB_EVENT_PATH"
select_tag true
GITHUB_REF_TYPE=branch select_tag false
GITHUB_EVENT_NAME=pull_request select_tag false
GITHUB_REPOSITORY=test/fork select_tag false
GITHUB_REF_NAME=v1.0.0 select_tag false
GITHUB_REF_NAME=1.0.0-rc.1 select_tag false
for change in '"created":false' '"forced":true' '"deleted":true'; do
    echo "{\"created\":true,\"forced\":false,\"deleted\":false,$change}" > "$GITHUB_EVENT_PATH"
    select_tag false
done
echo '{"created":true,"forced":false,"deleted":false}' > "$GITHUB_EVENT_PATH"
VERSION=1.0.1 expect_failure bash "$scripts/source.sh" build
git switch -qc feature
git commit --allow-empty -qm 'Not on main'
git tag 1.0.1
GITHUB_REF_NAME=1.0.1 GITHUB_SHA=$(git rev-parse HEAD) select_tag false
expect_failure bash "$scripts/source.sh" verify
git switch -q main
bash "$scripts/source.sh" verify
git update-ref -d refs/remotes/origin/main
expect_failure bash "$scripts/source.sh" select
git fetch -q origin
echo 'PASS tag event, source version and main ancestry'

matrix=$(bash "$scripts/assets.sh" matrix)
test "$(jq length <<< "$matrix")" = 11
make_bundles() {
    mkdir -p artifacts downloads
    local prefix="artifacts/boxrig-$GITHUB_REF_NAME"
    (cd library && zip -qr "../$prefix-arduino.zip" boxrig)
    echo 'native' > "$prefix-linux-x86_64.tar.gz"
    echo 'extra' > "$prefix-test.zip"
    for target in $(jq -r '.[]' <<< "$matrix"); do
        case $target in
            linux-*) echo "$target" > "$prefix-$target.tar.gz" ;;
            win32) for arch in i686 amd64; do echo "$arch" > "$prefix-win32-$arch.zip"; done ;;
        esac
        bash "$scripts/assets.sh" record "$target"
        mv bundle "downloads/release-$target"
    done
}
mkdir -p library/boxrig/src
echo first > library/boxrig/src/boxrig.h
echo old > library/boxrig/old
make_bundles
bash "$scripts/assets.sh" verify
test "$(find verified -type f | wc -l)" = 12
archive=boxrig-1.0.0-arduino.zip
mv downloads/release-arduino/"$archive" .
expect_failure bash "$scripts/assets.sh" verify
cp "$archive" downloads/release-arduino/
cp "$archive" downloads/release-win32/
expect_failure bash "$scripts/assets.sh" verify
mv downloads/release-win32/"$archive" duplicate
echo bad >> downloads/release-arduino/"$archive"
expect_failure bash "$scripts/assets.sh" verify
mv "$archive" downloads/release-arduino/
GITHUB_SHA=bad expect_failure bash "$scripts/assets.sh" verify
bash "$scripts/assets.sh" verify
echo 'PASS exact release file list, source commit and SHA-256'
