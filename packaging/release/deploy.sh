#!/bin/bash
# Build the destination tree from an empty index so removed files stay removed.
set -euo pipefail
tag=$GITHUB_REF_NAME
source_commit=$(git rev-parse --verify "$GITHUB_SHA^{commit}")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
unzip -q "verified/boxrig-$tag-arduino.zip" -d "$root"
cd "$root/boxrig"
if [[ -n $(find . \( -name .git -o -name .github -o -type l \) -print -quit) ]]; then
    echo 'Unexpected Git metadata or link in the library.' >&2
    exit 1
fi
git init -qb main
git remote add origin https://github.com/kekyo/boxrig-artifacts.git
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
# Read the short-lived App token only when Git requests credentials.
# shellcheck disable=SC2016
git config credential.helper '!f() { if [ "$1" = get ]; then echo username=x-access-token; echo "password=$GH_TOKEN"; fi; }; f'
export GIT_TERMINAL_PROMPT=0
git fetch -q --tags origin
git add -f .
tree=$(git write-tree)
ref=refs/tags/$tag
if ! git show-ref --verify --quiet "$ref"; then
    [[ ${RELEASE_DRAFT:-true} == true ]] || { echo 'Published release has no destination tag.' >&2; exit 1; }
    parent=()
    if git show-ref --verify --quiet refs/remotes/origin/main; then
        parent=(-p refs/remotes/origin/main)
    fi
    revision=$(git commit-tree "$tree" "${parent[@]}" -m "boxrig $tag" -m "Source-Commit: $source_commit")
    git tag "$tag" "$revision"
    git push --atomic origin "$revision:refs/heads/main" "$ref"
fi
# Re-read the remote tag even on a retry. A past version need not be the tip.
git fetch -q origin "$ref"
revision=$(git rev-parse 'FETCH_HEAD^{commit}')
if [[ $(git rev-parse "$revision^{tree}") != "$tree" ||
      $(git show -s --format='%(trailers:key=Source-Commit,valueonly)' "$revision") != "$source_commit" ]]; then
    echo "Destination tag $tag conflicts with $source_commit or the library contents." >&2
    exit 1
fi
echo "kekyo/boxrig $tag $source_commit -> kekyo/boxrig-artifacts $tag $revision"
echo "revision=$revision" >> "$GITHUB_OUTPUT"
