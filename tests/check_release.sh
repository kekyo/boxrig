#!/bin/bash
# Simulate tag events and release retries using local Git remotes only.
set -euo pipefail
bash tests/check_platformio_release.sh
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
git -C "$root/origin" update-ref -d refs/tags/1.0.0
expect_failure bash "$scripts/source.sh" verify
git -C "$root/origin" update-ref refs/tags/1.0.0 "$GITHUB_SHA"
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

# The mock only accepts requests for the original repository. Never authenticate.
export FAKE_RELEASE="$root/release.json" FAKE_LOG="$root/requests"
export GH_TOKEN=test GIT_TERMINAL_PROMPT=0
echo '[]' > "$FAKE_RELEASE"
cat > "$root/bin/gh" <<'EOF'
#!/bin/bash
set -euo pipefail
state=$FAKE_RELEASE
update() {
    jq "$@" "$state" > "$state.new"
    mv "$state.new" "$state"
}
if [[ $1 == api ]]; then
    case "$*" in
        "api --paginate repos/kekyo/boxrig/releases?per_page=100")
            if [[ -f $state.previous ]]; then
                cat "$state.previous"
                if [[ $FAKE_LAG == once ]]; then rm "$state.previous"; fi
            else
                cat "$state"
            fi
            exit ;;
        "api --method DELETE repos/kekyo/boxrig/releases/assets/"*)
            echo "$*" >> "$FAKE_LOG"
            update --argjson id "${4##*/}" '.[0].assets |= map(select(.id != $id))'
            exit ;;
        *) exit 2 ;;
    esac
fi
[[ "$1" == release && "$3" == "$GITHUB_REF_NAME" && "$*" == *" --repo kekyo/boxrig"* ]]
echo "$*" >> "$FAKE_LOG"
if [[ -n ${FAKE_LAG:-} ]]; then cp "$state" "$state.previous"; fi
case $2 in
    create)
        [[ "$*" == *'--draft'* && "$*" == *'--verify-tag'* ]]
        update --arg tag "$3" '[{tag_name:$tag, draft:true, prerelease:false, assets:[]}]' ;;
    upload)
        [[ "$*" != *'--clobber'* ]]
        digest=$(sha256sum "$4" | cut -d' ' -f1)
        name=${4##*/}
        id=$(jq '.[0].assets | length + 1' "$state")
        if [[ $id == 3 && -n ${FAIL_UPLOAD:-} ]]; then
            update --arg name "$name" '.[0].assets += [{id:3,name:$name,state:"starter",size:0}]'
            exit 1
        fi
        update --arg name "$name" --arg digest "sha256:$digest" --argjson id "$id" \
            '.[0].assets += [{id:$id, name:$name, digest:$digest, state:"uploaded",size:1}]' ;;
    edit)
        [[ "$*" == *'--draft=false'* ]]
        # gh verifies the --tag option, not the positional release identifier.
        if [[ -n ${TAG_REMOVED:-} && "$*" == *" --tag $3 "* && "$*" == *'--verify-tag'* ]]; then
            exit 1
        fi
        [[ -z ${FAIL_PUBLISH:-} ]]
        update '.[0].draft = false' ;;
    *) exit 2 ;;
esac
EOF
chmod +x "$root/bin/gh"

check_delayed_updates() {
    # Simulate a stale list after each write, without waiting for real time to pass.
    local -x FAKE_RELEASE="$root/lag.json" FAKE_LOG="$root/lag-requests" FAKE_LAG=once
    local -x GITHUB_OUTPUT="$root/lag-outputs"
    ln -s /bin/true "$root/bin/sleep"
    echo '[]' > "$FAKE_RELEASE"
    bash "$scripts/github.sh" draft
    jq -e '.[0].draft and (.[0].assets | length == 12)' "$FAKE_RELEASE" >/dev/null
    bash "$scripts/github.sh" publish
    jq -e '.[0].draft == false' "$FAKE_RELEASE" >/dev/null
    test "$(cat "$GITHUB_OUTPUT")" = $'draft=true\ndraft=false'
    test "$(grep -c '^release create ' "$FAKE_LOG")" = 1
    test "$(grep -c '^release upload ' "$FAKE_LOG")" = 12
    test "$(grep -c '^release edit ' "$FAKE_LOG")" = 1

    echo '[]' > "$FAKE_RELEASE"
    : > "$FAKE_LOG"
    FAKE_LAG=always expect_failure bash "$scripts/github.sh" draft
    grep -Fq "Timed out waiting for $GITHUB_REF_NAME after create" "$root/failure"
    test "$(wc -l < "$FAKE_LOG")" = 1
    grep -q '^release create ' "$FAKE_LOG"
    rm "$root/bin/sleep"
}
check_delayed_updates
echo 'PASS delayed release updates, no repeated writes and bounded draft lookup'

git init -q --bare -b main "$root/destination"
destination="$root/destination"
git config --global "url.file://$destination.insteadOf" https://github.com/kekyo/boxrig-artifacts.git
FAIL_UPLOAD=1 expect_failure bash "$scripts/github.sh" draft
jq -e '.[0].draft and .[0].assets[2].state == "starter"' "$FAKE_RELEASE" >/dev/null
test -z "$(git -C "$destination" tag)"
bash "$scripts/github.sh" draft
jq -e '.[0].draft and (.[0].assets | length == 12)' "$FAKE_RELEASE" >/dev/null
test "$(grep -c '^release upload ' "$FAKE_LOG")" = 13
test "$(grep -c '^api --method DELETE ' "$FAKE_LOG")" = 1
echo 'PASS interrupted draft, empty starter and missing attachments'

deploy() {
    bash "$scripts/deploy.sh"
}
GIT_ALLOW_PROTOCOL=none expect_failure deploy
RELEASE_DRAFT=false expect_failure deploy
cat > "$destination/hooks/update" <<'EOF'
#!/bin/bash
[[ $1 != refs/tags/* ]]
EOF
chmod +x "$destination/hooks/update"
expect_failure deploy
test -z "$(git -C "$destination" for-each-ref)"
jq -e '.[0].draft' "$FAKE_RELEASE" >/dev/null
mv "$destination/hooks/update" "$root/disabled-hook"
deploy
first=$(git -C "$destination" rev-parse main)
test "$first" = "$(git -C "$destination" rev-parse 1.0.0)"
test "$(git -C "$destination" ls-tree -r --name-only main)" = $'old\nsrc/boxrig.h'
TAG_REMOVED=1 expect_failure bash "$scripts/github.sh" publish
jq -e '.[0].draft' "$FAKE_RELEASE" >/dev/null
FAIL_PUBLISH=1 expect_failure bash "$scripts/github.sh" publish
jq -e '.[0].draft' "$FAKE_RELEASE" >/dev/null
deploy
test "$first" = "$(git -C "$destination" rev-parse main)"
bash "$scripts/github.sh" publish
jq -e '.[0].draft == false' "$FAKE_RELEASE" >/dev/null
cp "$FAKE_LOG" before
bash "$scripts/github.sh" draft
bash "$scripts/github.sh" publish
cmp before "$FAKE_LOG"
cp "$FAKE_RELEASE" original
jq '.[0].assets[0].digest = "different"' original > "$FAKE_RELEASE"
expect_failure bash "$scripts/github.sh" draft
jq '.[0].assets[0] |= (.state = "starter" | .size = 0)' original > "$FAKE_RELEASE"
expect_failure bash "$scripts/github.sh" publish
cmp before "$FAKE_LOG"
mv original "$FAKE_RELEASE"
echo 'PASS atomic push, publish retry and immutable published files'

GITHUB_REF_NAME=1.1.0
git commit -qm 'Second version' --allow-empty
git tag -am 'Second' "$GITHUB_REF_NAME"
GITHUB_SHA=$(git rev-parse HEAD)
git commit -qm 'Ahead' --allow-empty
git push -q origin main refs/tags/1.1.0
git checkout -q --detach "$GITHUB_REF_NAME"
select_tag true
bash "$scripts/source.sh" verify
mv library/boxrig/old removed
echo second > library/boxrig/src/boxrig.h
mv downloads first-downloads
mv verified first-verified
make_bundles
bash "$scripts/assets.sh" verify
deploy
second=$(git -C "$destination" rev-parse main)
test "$first" = "$(git -C "$destination" rev-parse main^)"
test "$(git -C "$destination" ls-tree -r --name-only 1.1.0)" = src/boxrig.h
test "$(git -C "$destination" show 1.1.0:src/boxrig.h)" = second
GITHUB_SHA=$(git rev-parse HEAD~1) expect_failure deploy
mv verified second-verified
mv first-verified verified
GITHUB_REF_NAME=1.0.0
GITHUB_SHA=$(git rev-parse "$GITHUB_REF_NAME")
deploy
test "$second" = "$(git -C "$destination" rev-parse main)"
cp second-verified/boxrig-1.1.0-arduino.zip "verified/$archive"
expect_failure deploy
test "$first" = "$(git -C "$destination" rev-parse 1.0.0)"
echo 'PASS annotated tag behind main, deleted files, earlier rerun and conflicting tag'
