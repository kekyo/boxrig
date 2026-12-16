#!/bin/bash
# Operate exclusively on the source repository's release. A retry can only add
# missing files to a draft or replace an empty upload left by a failed request.
set -euo pipefail
repo=kekyo/boxrig
tag=$GITHUB_REF_NAME
mode=$1
[[ $mode == draft || $mode == publish ]]
files=(verified/*)
[[ ${#files[@]} == 12 ]]
lookup() {
    gh api --paginate "repos/$repo/releases?per_page=100" |
        jq -sc --arg tag "$tag" '[.[][] | select(.tag_name == $tag)] |
            if length > 1 then error("ambiguous release for \($tag)") else .[0] end |
            if . == null or (.prerelease == false and (.draft | type == "boolean")
                and (.assets | type == "array")) then .
            else error("unexpected release for \($tag)") end'
}
expected=$(sha256sum "${files[@]}" | jq -Rsc '
    split("\n") | map(select(length > 0) | split("  verified/") |
        {name:.[1], digest:("sha256:" + .[0]), state:"uploaded"}) | sort_by(.name)')
check_all() {
    jq -e --argjson expected "$expected" '
        (.assets | map({name, digest, state}) | sort_by(.name)) == $expected
    ' <<< "$release" >/dev/null || { echo "Unexpected attachments for $tag" >&2; exit 1; }
}
check_draft_assets() {
    jq -e --argjson expected "$expected" '
        (.assets | length == (unique_by(.name) | length)) and
        all(.assets[]; . as $asset | any($expected[];
            .name == $asset.name and
            (($asset.state == "uploaded" and $asset.digest == .digest) or
             ($asset.state == "starter" and $asset.size == 0))))' <<< "$release" >/dev/null ||
        { echo "Conflicting draft assets for $tag" >&2; exit 1; }
}
# A successful write can precede its appearance in the release list.
# Only repeat the read. API errors and conflicting releases must still fail.
wait_for_update() {
    local operation=$1 delay
    for delay in 0 1 2 4 8 16; do
        if (( delay > 0 )); then
            echo "Waiting for $tag after $operation, retrying in ${delay}s" >&2
            sleep "$delay"
        fi
        release=$(lookup)
        [[ $release != null ]] || continue
        if [[ $operation == publish ]]; then
            jq -e '.draft == false' <<< "$release" >/dev/null || continue
        else
            jq -e '.draft == true' <<< "$release" >/dev/null ||
                { echo "Expected a draft for $tag after $operation" >&2; exit 1; }
            if [[ $operation == upload ]]; then
                check_draft_assets
                jq -e --argjson count "${#files[@]}" '
                    [.assets[] | select(.state == "uploaded")] | length == $count
                ' <<< "$release" >/dev/null || continue
            fi
        fi
        return 0
    done
    echo "Timed out waiting for $tag after $operation" >&2
    exit 1
}
release=$(lookup)
if [[ $release == null ]]; then
    [[ $mode == draft ]] || { echo "Missing release for $tag" >&2; exit 1; }
    gh release create "$tag" --verify-tag --draft --target main --repo "$repo"
    wait_for_update create
fi
draft=$(jq -r .draft <<< "$release")
if [[ $mode == draft && $draft == true ]]; then
    # Reject conflicts before making any changes to this draft.
    check_draft_assets
    for file in "${files[@]}"; do
        asset=$(jq -c --arg name "${file##*/}" '.assets[] | select(.name == $name)' <<< "$release")
        if [[ -n $asset ]]; then
            if [[ $(jq -r .state <<< "$asset") == uploaded ]]; then continue; fi
            id=$(jq -er '.id | numbers' <<< "$asset")
            gh api --method DELETE "repos/$repo/releases/assets/$id"
        fi
        gh release upload "$tag" "$file" --repo "$repo"
    done
    wait_for_update upload
fi
check_all
if [[ $mode == publish && $draft == true ]]; then
    # gh only evaluates --verify-tag when the --tag option is present.
    # https://github.com/cli/cli/blob/v2.103.3/pkg/cmd/release/edit/edit.go#L115-L124
    gh release edit "$tag" --tag "$tag" --draft=false --verify-tag --repo "$repo"
    wait_for_update publish
    check_all
fi
echo "draft=$(jq -r .draft <<< "$release")" >> "$GITHUB_OUTPUT"
