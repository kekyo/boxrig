#!/bin/bash
# Gate a tag push, then bind each build and publication to the selected revision.
set -euo pipefail
tag=$GITHUB_REF_NAME
skip() {
    echo 'eligible=false' >> "$GITHUB_OUTPUT"
    exit 0
}
if [[ $1 == select ]]; then
    [[ $GITHUB_REPOSITORY == kekyo/boxrig && $GITHUB_EVENT_NAME == push && $GITHUB_REF_TYPE == tag ]] || skip
    [[ $tag =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || skip
    jq -e '.created == true and .deleted == false and .forced == false' "$GITHUB_EVENT_PATH" >/dev/null || skip
fi

commit=$(git rev-parse --verify "refs/tags/$tag^{commit}")
event=$(git rev-parse --verify "$GITHUB_SHA^{commit}")
[[ $commit == "$event" && $commit == "$(git rev-parse HEAD)" ]] || {
    echo "Tag $tag, event and checkout must refer to the same commit." >&2
    exit 1
}
if git merge-base --is-ancestor "$commit" refs/remotes/origin/main; then
    echo "Source: $tag $commit"
else
    status=$?
    if [[ $status == 1 && $1 == select ]]; then skip; fi
    exit "$status"
fi
case $1 in
    select) echo 'eligible=true' >> "$GITHUB_OUTPUT" ;;
    build)
        version=$(npx --yes screw-up format -f -e '{version}')
        [[ $version == "$tag" ]] || { echo "Expected $tag, got $version" >&2; exit 1; } ;;
    verify)
        # Check the live tag again, including the peeled commit for annotated tags.
        remote=$(git ls-remote --exit-code origin "refs/tags/$tag" "refs/tags/$tag^{}" | tail -1 | cut -f1)
        [[ $remote == "$commit" ]] || { echo "Tag $tag has moved." >&2; exit 1; } ;;
    *) exit 2 ;;
esac
